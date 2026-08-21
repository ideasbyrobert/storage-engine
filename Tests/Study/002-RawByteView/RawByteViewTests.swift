import Foundation
import PreRelational
import XCTest

final class RawByteViewTests: XCTestCase
{
    private let poison: UInt8 = 0xFF

    func testWritingThroughARawByteViewOverwritesTheTypedFields() throws
    {
        var page = Page()
        page_init(&page, 7)

        XCTAssertEqual(page.header.page_id, 7)
        XCTAssertEqual(page.header.slot_array_offset, UInt16(PAGE_SIZE))

        let bytesWritten = withUnsafeMutableBytes(of: &page)
        {
            buffer -> Int in
            buffer.copyBytes(from: repeatElement(poison, count: buffer.count))
            return buffer.count
        }

        XCTAssertEqual(bytesWritten, MemoryLayout<Page>.size)
        XCTAssertEqual(bytesWritten, Int(PAGE_SIZE))
        XCTAssertEqual(page.header.page_id, 0xFFFF_FFFF)
        XCTAssertEqual(page.header.slot_array_offset, 0xFFFF)
        XCTAssertEqual(
            withUnsafeBytes(of: page) { Array($0) },
            Array(repeating: poison, count: Int(PAGE_SIZE))
        )
    }
}
