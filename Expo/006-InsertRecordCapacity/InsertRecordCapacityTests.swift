import Foundation
import PreRelational
import XCTest

final class InsertRecordCapacityTests: XCTestCase
{
    private let recordWidth = 28
    private let slotWidth = MemoryLayout<Slot>.size
    private let dataAreaStart = Int(PAGE_HEADER_SIZE)
    private let pageEnd = Int(PAGE_SIZE)

    func testFillingThePageToItsExactCapacityThenRefusingFurtherInsertsWithoutDisturbingStoredRecords() throws
    {
        var page = Page()
        page_init(&page, 3)

        let capacity = (pageEnd - dataAreaStart) / (recordWidth + slotWidth)
        var recordIds: [RID] = []

        for recordNumber in 0 ..< capacity {
            recordIds.append(try XCTUnwrap(insert(recordNumbered: recordNumber, into: &page)))
        }

        let meetingPoint = dataAreaStart + capacity * recordWidth

        XCTAssertEqual(meetingPoint, pageEnd - capacity * slotWidth)
        XCTAssertEqual(recordIds.map { Int($0.page_id) }, Array(repeating: 3, count: capacity))
        XCTAssertEqual(recordIds.map { Int($0.slot_num) }, Array(0 ..< capacity))
        XCTAssertEqual(Int(page.header.slot_count), capacity)
        XCTAssertEqual(Int(page.header.free_space_offset), meetingPoint)
        XCTAssertEqual(Int(page.header.slot_array_offset), meetingPoint)

        let filledPage = bytes(of: page)

        XCTAssertNil(insert(recordNumbered: capacity, into: &page))
        XCTAssertNil(insert([0xAB], into: &page))
        XCTAssertEqual(bytes(of: page), filledPage)
        XCTAssertEqual(
            try recordIds.map { try storedBytes(at: $0, in: page) },
            (0 ..< capacity).map { payload(forRecordNumbered: $0) }
        )
    }

    private func insert(recordNumbered recordNumber: Int, into page: inout Page) -> RID?
    {
        insert(payload(forRecordNumbered: recordNumber), into: &page)
    }

    private func insert(_ payload: [UInt8], into page: inout Page) -> RID?
    {
        var recordId = RID()

        guard page_insert_record(&page, payload, UInt16(payload.count), &recordId) else { return nil }

        return recordId
    }

    private func payload(forRecordNumbered recordNumber: Int) -> [UInt8]
    {
        Array(repeating: UInt8(truncatingIfNeeded: recordNumber), count: recordWidth)
    }

    private func storedBytes(at recordId: RID, in page: Page) throws -> [UInt8]
    {
        try withUnsafePointer(to: page)
        {
            pointer in
            var length: UInt16 = 0
            let record = try XCTUnwrap(page_get_record(pointer, recordId.slot_num, &length))

            return Array(UnsafeRawBufferPointer(start: record, count: Int(length)))
        }
    }

    private func bytes(of page: Page) -> [UInt8]
    {
        withUnsafeBytes(of: page) { Array($0) }
    }
}
