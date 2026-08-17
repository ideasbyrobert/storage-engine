import PreRelational
import XCTest

final class DiskRoundTripTests: PreRelationalTestCase
{
    private let record = "PAYLOAD_STORED_TO_RAW_SECTORS_007"
    private let pageId: UInt32 = 5

    func testLoadedPageCarriesTheHeaderItWasWrittenWith() throws
    {
        try writePage(pageId, containing: record)

        let loadedPage = try readPage(pageId)

        XCTAssertEqual(loadedPage.header.page_id, pageId)
        XCTAssertEqual(loadedPage.header.slot_count, 1)
        XCTAssertEqual(loadedPage.header.free_space_offset, UInt16(PageLayout.headerSize) + record.sizeOnDisk)
    }

    func testLoadedPageReturnsTheRecordItWasWrittenWith() throws
    {
        try writePage(pageId, containing: record)

        var loadedPage = try readPage(pageId)
        var recordSize: UInt16 = 0
        let recordStart = try XCTUnwrap(page_get_record(&loadedPage, 0, &recordSize))

        XCTAssertEqual(recordSize, record.sizeOnDisk)
        XCTAssertEqual(String(cString: recordStart), record)
    }

    func testEmptySlotIsRefusedRatherThanGuessed() throws
    {
        try writePage(pageId, containing: record)

        var loadedPage = try readPage(pageId)
        var recordSize: UInt16 = 0

        XCTAssertNil(page_get_record(&loadedPage, 1, &recordSize))
    }

    func testUnwrittenPageCannotBeRead() throws
    {
        try writePage(pageId, containing: record)

        XCTAssertThrowsError(try readPage(pageId + 1))
    }
}
