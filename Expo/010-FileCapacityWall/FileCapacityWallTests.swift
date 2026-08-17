import Foundation
import PreRelational
import XCTest

final class FileCapacityWallTests: XCTestCase
{
    private let cappedPageCount: UInt32 = 8
    private let pageSize = Int(PAGE_SIZE)

    func testFileGrowsOnePageAtATimeUntilItsCappedCapacityRefusesTheNextPageWithoutDisturbingWhatFits() throws
    {
        let path = temporaryDatabasePath()
        let descriptor = path.withCString { disk_open($0) }
        let originalLimit = fileSizeLimit()
        let originalHandler = signal(SIGXFSZ, SIG_IGN)

        defer
        {
            restore(fileSizeLimit: originalLimit)
            signal(SIGXFSZ, originalHandler)
            disk_close(descriptor)
            unlink(path)
        }

        XCTAssertGreaterThanOrEqual(descriptor, 0)

        let cappedCapacity = Int(cappedPageCount) * pageSize

        cap(fileSizeAt: cappedCapacity)

        var sizeAfterEachWrite: [Int] = []

        for pageId in 0 ..< cappedPageCount
        {
            XCTAssertEqual(errnoFromWriting(page: pageId, to: descriptor), 0)
            sizeAfterEachWrite.append(size(ofFileAt: path))
        }

        XCTAssertEqual(sizeAfterEachWrite, (1 ... Int(cappedPageCount)).map { $0 * pageSize })
        XCTAssertEqual(sizeAfterEachWrite.last, cappedCapacity)

        XCTAssertEqual(errnoFromWriting(page: cappedPageCount, to: descriptor), EFBIG)
        XCTAssertEqual(size(ofFileAt: path), cappedCapacity)

        XCTAssertEqual(errnoFromWriting(page: cappedPageCount + 1, to: descriptor), EFBIG)
        XCTAssertEqual(size(ofFileAt: path), cappedCapacity)

        var beyondTheWall = Page()

        XCTAssertFalse(disk_read_page(descriptor, cappedPageCount, &beyondTheWall))
        XCTAssertEqual(storedPageIds(in: descriptor), Array(0 ..< cappedPageCount))
    }

    private func errnoFromWriting(page pageId: UInt32, to descriptor: Int32) -> Int32
    {
        var page = Page()
        page_init(&page, pageId)
        errno = 0

        guard disk_write_page(descriptor, pageId, &page) else { return errno }

        return 0
    }

    private func storedPageIds(in descriptor: Int32) -> [UInt32]
    {
        (0 ..< cappedPageCount).compactMap
        {
            pageId in
            var page = Page()

            guard disk_read_page(descriptor, pageId, &page) else { return nil }

            return page.header.page_id
        }
    }

    private func temporaryDatabasePath() -> String
    {
        URL.temporaryDirectory
            .appending(path: "expo-file-capacity-wall-\(UUID().uuidString).db")
            .path(percentEncoded: false)
    }

    private func size(ofFileAt path: String) -> Int
    {
        var info = stat()

        guard stat(path, &info) == 0 else { return -1 }

        return Int(info.st_size)
    }

    private func fileSizeLimit() -> rlimit
    {
        var limit = rlimit()
        getrlimit(RLIMIT_FSIZE, &limit)

        return limit
    }

    private func cap(fileSizeAt bytes: Int)
    {
        var limit = fileSizeLimit()
        limit.rlim_cur = rlim_t(bytes)

        XCTAssertEqual(setrlimit(RLIMIT_FSIZE, &limit), 0)
    }

    private func restore(fileSizeLimit limit: rlimit)
    {
        var restored = limit
        setrlimit(RLIMIT_FSIZE, &restored)
    }
}
