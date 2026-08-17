import Foundation
import PreRelational
import XCTest

class PreRelationalTestCase: XCTestCase
{
    enum Failure: Error
    {
        case couldNotOpen(path: String)
        case couldNotMeasure
        case couldNotInsert(record: String)
        case couldNotWrite(page: UInt32)
        case couldNotRead(page: UInt32)
        case shortRead(offset: off_t, expected: Int, actual: Int)
    }

    private(set) var descriptor: Int32 = -1

    private var path = ""

    override func setUpWithError() throws
    {
        path = URL.temporaryDirectory
            .appending(path: "pre-relational-\(UUID().uuidString).db")
            .path(percentEncoded: false)

        descriptor = path.withCString { disk_open($0) }

        guard descriptor >= 0 else
        {
            throw Failure.couldNotOpen(path: path)
        }
    }

    override func tearDownWithError() throws
    {
        disk_close(descriptor)
        unlink(path)

        descriptor = -1
    }

    var sizeInBytes: off_t
    {
        get throws
        {
            var status = stat()

            guard fstat(descriptor, &status) == 0 else
            {
                throw Failure.couldNotMeasure
            }

            return status.st_size
        }
    }

    @discardableResult
    func writePage(_ pageId: UInt32, containing record: String) throws -> RID
    {
        var page = Page()
        page_init(&page, pageId)

        var recordId = RID()
        let inserted = record.withCString
        {
            page_insert_record(&page, $0, record.sizeOnDisk, &recordId)
        }

        guard inserted else
        {
            throw Failure.couldNotInsert(record: record)
        }

        guard disk_write_page(descriptor, pageId, &page) else
        {
            throw Failure.couldNotWrite(page: pageId)
        }

        return recordId
    }

    func readPage(_ pageId: UInt32) throws -> Page
    {
        var page = Page()

        guard disk_read_page(descriptor, pageId, &page) else
        {
            throw Failure.couldNotRead(page: pageId)
        }

        return page
    }

    func bytes(at offset: off_t, count: Int) throws -> [UInt8]
    {
        var buffer = [UInt8](repeating: 0, count: count)
        let bytesRead = pread(descriptor, &buffer, count, offset)

        guard bytesRead == count else
        {
            throw Failure.shortRead(offset: offset, expected: count, actual: bytesRead)
        }

        return buffer
    }
}
