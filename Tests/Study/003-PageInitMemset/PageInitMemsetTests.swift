import Foundation
import PreRelational
import XCTest

final class PageInitMemsetTests: XCTestCase
{
    private let assignedHeaderFieldsWidth = MemoryLayout<UInt32>.size * 2 + MemoryLayout<UInt16>.size * 3

    func testInitializingPageZeroesEveryByteBeyondTheAssignedHeaderFields() throws
    {
        var page = Page()

        withUnsafeMutableBytes(of: &page)
        {
            buffer in buffer.copyBytes(
                    from: repeatElement(0xFF, count: buffer.count)
                )
        }

        page_init(&page, 7)

        let bytes = withUnsafeBytes(of: page) { Array($0) }
        let survivingBytes = bytes.dropFirst(assignedHeaderFieldsWidth).filter { $0 != 0 }

        XCTAssertEqual(bytes.count, Int(PAGE_SIZE))
        XCTAssertEqual(survivingBytes, [])
    }
}
