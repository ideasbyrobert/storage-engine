import PreRelational
import XCTest

final class PageByteLayoutTests: PreRelationalTestCase
{
    private let record = "BYTES"
    private let pageId: UInt32 = 5

    func testPageLandsAtPageIdTimesPageSize() throws
    {
        try writePage(pageId, containing: record)

        XCTAssertEqual(try sizeInBytes, PageLayout.startOfPage(pageId) + PageLayout.pageSize)
    }

    func testBytesBeforeTheWrittenPageAreNeverAllocated() throws
    {
        try writePage(pageId, containing: record)

        let byteBeforePage = try bytes(at: PageLayout.startOfPage(pageId) - 1, count: 1)

        XCTAssertEqual(byteBeforePage, [0])
    }

    func testHeaderFieldsOccupyTheirDeclaredOffsets() throws
    {
        try writePage(pageId, containing: record)

        try assertHeaderField(.pageId, holds: pageId)
        try assertHeaderField(.lsn, holds: 0)
        try assertHeaderField(.slotCount, holds: 1)
        try assertHeaderField(.freeSpaceOffset, holds: UInt32(PageLayout.headerSize) + UInt32(record.sizeOnDisk))
        try assertHeaderField(.slotArrayOffset, holds: UInt32(PageLayout.startOfSlot(0)))
    }

    func testRecordBytesBeginWhereTheHeaderEnds() throws
    {
        try writePage(pageId, containing: record)

        let recordBytes = try bytes(at: startOfRecord, count: Int(record.sizeOnDisk))

        XCTAssertEqual(recordBytes, record.nullTerminatedBytes)
    }

    func testSlotArrayGrowsDownwardFromTheEndOfThePage() throws
    {
        try writePage(pageId, containing: record)

        let slotBytes = try bytes(at: startOfFirstSlot, count: Int(PageLayout.slotSize))
        let expectedSlot = UInt32(PageLayout.headerSize).littleEndianBytes(width: 2)
                         + UInt32(record.sizeOnDisk).littleEndianBytes(width: 2)

        XCTAssertEqual(slotBytes, expectedSlot)
    }

    func testInsertingReturnsRecordIdentifierNamingPageAndSlot() throws
    {
        let recordId = try writePage(pageId, containing: record)

        XCTAssertEqual(recordId.page_id, pageId)
        XCTAssertEqual(recordId.slot_num, 0)
    }
}

private extension PageByteLayoutTests
{
    var startOfRecord: off_t
    {
        PageLayout.startOfPage(pageId) + PageLayout.headerSize
    }

    var startOfFirstSlot: off_t
    {
        PageLayout.startOfPage(pageId) + PageLayout.startOfSlot(0)
    }

    func assertHeaderField(_ field: HeaderField,
                           holds expected: UInt32,
                           file: StaticString = #filePath,
                           line: UInt = #line) throws
    {
        let fieldStart = PageLayout.startOfPage(pageId) + field.offset
        let actual = try bytes(at: fieldStart, count: field.width)

        XCTAssertEqual(actual,
                       expected.littleEndianBytes(width: field.width),
                       "\(field)",
                       file: file,
                       line: line)
    }
}
