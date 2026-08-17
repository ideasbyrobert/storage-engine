import Foundation
import PreRelational
import XCTest

final class PageReinitializationTests: XCTestCase
{
    private let record = Array("expo".utf8)

    func testInitializingAPopulatedPageOverwritesItsRecordBytesAndHeader() throws
    {
        var page = Page()
        page_init(&page, 7)

        var rid = RID()
        let inserted = record.withUnsafeBytes
        {
            buffer in page_insert_record(&page, buffer.baseAddress, UInt16(buffer.count), &rid)
        }

        let payloadRange = Int(PAGE_HEADER_SIZE) ..< Int(PAGE_HEADER_SIZE) + record.count
        let populatedBytes = withUnsafeBytes(of: page) { Array($0) }

        XCTAssertTrue(inserted)
        XCTAssertEqual(rid.slot_num, 0)
        XCTAssertEqual(page.header.slot_count, 1)
        XCTAssertEqual(page.header.free_space_offset, UInt16(payloadRange.upperBound))
        XCTAssertEqual(Array(populatedBytes[payloadRange]), record)

        page_init(&page, 7)

        let reinitializedBytes = withUnsafeBytes(of: page) { Array($0) }

        XCTAssertEqual(page.header.page_id, 7)
        XCTAssertEqual(page.header.slot_count, 0)
        XCTAssertEqual(page.header.free_space_offset, UInt16(PAGE_HEADER_SIZE))
        XCTAssertEqual(page.header.slot_array_offset, UInt16(PAGE_SIZE))
        XCTAssertNil(page_get_record(&page, rid.slot_num, nil))
        XCTAssertNotEqual(reinitializedBytes, populatedBytes)
        XCTAssertEqual(
            Array(reinitializedBytes.dropFirst(Int(PAGE_HEADER_SIZE))),
            Array(repeating: 0, count: Int(PAGE_SIZE) - Int(PAGE_HEADER_SIZE))
        )
    }
}
