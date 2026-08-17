import Foundation
import PreRelational
import XCTest

final class DiskWritePageTests: XCTestCase
{
    private let pageId: UInt32 = 3

    func testWritingPagePlacesItsBytesAtPageIdTimesPageSize() throws
    {
        let path = URL.temporaryDirectory
            .appending(path: "expo-disk-write-page-\(UUID().uuidString).db")
            .path(percentEncoded: false)

        let descriptor = path.withCString { disk_open($0) }

        defer
        {
            disk_close(descriptor)
            unlink(path)
        }

        var page = Page()
        page_init(&page, pageId)

        XCTAssertTrue(disk_write_page(descriptor, pageId, &page))

        let expected = withUnsafeBytes(of: page) { Array($0) }
        var actual = [UInt8](repeating: 0, count: expected.count)
        let bytesRead = pread(descriptor, &actual, actual.count, off_t(pageId) * off_t(PAGE_SIZE))

        XCTAssertEqual(bytesRead, expected.count)
        XCTAssertEqual(actual, expected)
    }
}
