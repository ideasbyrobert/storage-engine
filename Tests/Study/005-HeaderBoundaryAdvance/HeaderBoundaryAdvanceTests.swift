import Foundation
import PreRelational
import XCTest

private enum AppendFailure: Error
{
    case pageRejectedTheRecord
}

private struct HeaderBoundaries: Equatable
{
    let slotCount: UInt16
    let freeSpaceOffset: UInt16
    let slotArrayOffset: UInt16

    init(slotCount: UInt16, freeSpaceOffset: UInt16, slotArrayOffset: UInt16)
    {
        self.slotCount = slotCount
        self.freeSpaceOffset = freeSpaceOffset
        self.slotArrayOffset = slotArrayOffset
    }

    init(_ header: PageHeader)
    {
        self.init(
            slotCount: header.slot_count,
            freeSpaceOffset: header.free_space_offset,
            slotArrayOffset: header.slot_array_offset
        )
    }
}

final class HeaderBoundaryAdvanceTests: XCTestCase
{
    private let dataAreaStart = UInt16(PAGE_HEADER_SIZE)
    private let pageEnd = UInt16(PAGE_SIZE)
    private let slotWidth = UInt16(MemoryLayout<Slot>.size)
    private let valueWidth = UInt16(MemoryLayout<UInt32>.size)

    func testAppendingThreeConsecutiveValuesWalksFreeSpaceForwardAndTheSlotArrayBackward() throws
    {
        var page = Page()
        page_init(&page, 7)

        XCTAssertEqual(
            HeaderBoundaries(page.header),
            HeaderBoundaries(slotCount: 0, freeSpaceOffset: dataAreaStart, slotArrayOffset: pageEnd)
        )

        let firstId = try append(101, to: &page)

        XCTAssertEqual(firstId.page_id, 7)
        XCTAssertEqual(firstId.slot_num, 0)
        XCTAssertEqual(
            HeaderBoundaries(page.header),
            HeaderBoundaries(
                slotCount: 1,
                freeSpaceOffset: dataAreaStart + valueWidth,
                slotArrayOffset: pageEnd - slotWidth
            )
        )
        XCTAssertEqual(slotDirectoryEntry(for: 0, in: page).offset, dataAreaStart)
        XCTAssertEqual(slotDirectoryEntry(for: 0, in: page).length, valueWidth)

        let secondId = try append(102, to: &page)

        XCTAssertEqual(secondId.page_id, 7)
        XCTAssertEqual(secondId.slot_num, 1)
        XCTAssertEqual(
            HeaderBoundaries(page.header),
            HeaderBoundaries(
                slotCount: 2,
                freeSpaceOffset: dataAreaStart + 2 * valueWidth,
                slotArrayOffset: pageEnd - 2 * slotWidth
            )
        )
        XCTAssertEqual(slotDirectoryEntry(for: 1, in: page).offset, dataAreaStart + valueWidth)
        XCTAssertEqual(slotDirectoryEntry(for: 1, in: page).length, valueWidth)

        let thirdId = try append(103, to: &page)

        XCTAssertEqual(thirdId.page_id, 7)
        XCTAssertEqual(thirdId.slot_num, 2)
        XCTAssertEqual(
            HeaderBoundaries(page.header),
            HeaderBoundaries(
                slotCount: 3,
                freeSpaceOffset: dataAreaStart + 3 * valueWidth,
                slotArrayOffset: pageEnd - 3 * slotWidth
            )
        )
        XCTAssertEqual(slotDirectoryEntry(for: 2, in: page).offset, dataAreaStart + 2 * valueWidth)
        XCTAssertEqual(slotDirectoryEntry(for: 2, in: page).length, valueWidth)

        XCTAssertEqual(
            bytes(of: page, at: dataAreaStart, count: 3 * valueWidth),
            littleEndianBytes(of: [101, 102, 103])
        )
        XCTAssertEqual(
            try [firstId, secondId, thirdId].map { try storedValue(at: $0, in: page) },
            [101, 102, 103]
        )

        let untouchedGap = bytes(
            of: page,
            at: dataAreaStart + 3 * valueWidth,
            count: pageEnd - 3 * slotWidth - dataAreaStart - 3 * valueWidth
        )

        XCTAssertEqual(untouchedGap, Array(repeating: 0, count: untouchedGap.count))
    }

    private func append(_ value: UInt32, to page: inout Page) throws -> RID
    {
        var recordId = RID()
        let payload = littleEndianBytes(of: [value])

        guard page_insert_record(&page, payload, UInt16(payload.count), &recordId) else {
            throw AppendFailure.pageRejectedTheRecord
        }

        return recordId
    }

    private func storedValue(at recordId: RID, in page: Page) throws -> UInt32
    {
        try withUnsafePointer(to: page)
        {
            pointer in
            var length: UInt16 = 0
            let record = try XCTUnwrap(page_get_record(pointer, recordId.slot_num, &length))

            XCTAssertEqual(length, valueWidth)

            return UnsafeRawPointer(record).loadUnaligned(as: UInt32.self)
        }
    }

    private func slotDirectoryEntry(for slotNumber: UInt16, in page: Page) -> Slot
    {
        let position = Int(pageEnd) - (Int(slotNumber) + 1) * Int(slotWidth)

        return withUnsafeBytes(of: page) { $0.loadUnaligned(fromByteOffset: position, as: Slot.self) }
    }

    private func bytes(of page: Page, at offset: UInt16, count: UInt16) -> [UInt8]
    {
        withUnsafeBytes(of: page) { Array($0[Int(offset) ..< Int(offset) + Int(count)]) }
    }

    private func littleEndianBytes(of values: [UInt32]) -> [UInt8]
    {
        values.flatMap { value in withUnsafeBytes(of: value.littleEndian) { Array($0) } }
    }
}
