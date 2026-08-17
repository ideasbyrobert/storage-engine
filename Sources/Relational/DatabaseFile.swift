import Foundation
import PreRelational

public final class DatabaseFile
{
    public enum Failure: Error
    {
        case couldNotOpen(path: String)
        case couldNotWrite(page: UInt32)
        case couldNotRead(page: UInt32)
        case pageIsFull(page: UInt32)
        case noRecord(page: UInt32, slot: UInt16)
    }

    public let path: String

    private let descriptor: Int32

    public init(path: String) throws
    {
        self.path = path
        self.descriptor = path.withCString { disk_open($0) }

        guard descriptor >= 0 else
        {
            throw Failure.couldNotOpen(path: path)
        }
    }

    @discardableResult
    public func appendRecord(_ bytes: [UInt8], toPage pageId: UInt32) throws -> RID
    {
        var page = pageOrEmpty(pageId)

        var recordId = RID()
        let inserted = bytes.withUnsafeBytes
        {
            page_insert_record(&page, $0.baseAddress, UInt16(bytes.count), &recordId)
        }

        guard inserted else
        {
            throw Failure.pageIsFull(page: pageId)
        }

        guard disk_write_page(descriptor, pageId, &page) else
        {
            throw Failure.couldNotWrite(page: pageId)
        }

        return recordId
    }

    public func record(at recordId: RID) throws -> [UInt8]
    {
        var page = try readPage(recordId.page_id)
        var size: UInt16 = 0

        guard let start = page_get_record(&page, recordId.slot_num, &size) else
        {
            throw Failure.noRecord(page: recordId.page_id, slot: recordId.slot_num)
        }

        return Array(UnsafeRawBufferPointer(start: UnsafeRawPointer(start), count: Int(size)))
    }

    public func recordCount(inPage pageId: UInt32) -> Int
    {
        Int(pageOrEmpty(pageId).header.slot_count)
    }

    public func readPage(_ pageId: UInt32) throws -> Page
    {
        var page = Page()

        guard disk_read_page(descriptor, pageId, &page) else
        {
            throw Failure.couldNotRead(page: pageId)
        }

        return page
    }

    public func close()
    {
        disk_close(descriptor)
    }
}

private extension DatabaseFile
{
    func pageOrEmpty(_ pageId: UInt32) -> Page
    {
        (try? readPage(pageId)) ?? emptyPage(pageId)
    }

    func emptyPage(_ pageId: UInt32) -> Page
    {
        var page = Page()
        page_init(&page, pageId)

        return page
    }
}
