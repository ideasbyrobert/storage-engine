import PreRelational
import Relational
import XCTest

final class SameBytesUnderneathTests: RelationalTestCase
{
    func testARowIsNothingButARecordInASlot() throws
    {
        let recordId = try table.insert(people.row(.integer(1), .text("Ada"), .text("London")))

        XCTAssertEqual(recordId.page_id, 0)
        XCTAssertEqual(recordId.slot_num, 0)
    }

    func testRowBytesAreTheColumnsLaidEndToEnd() throws
    {
        let recordId = try table.insert(people.row(.integer(1), .text("Ada"), .text("London")))

        let identifier: [UInt8] = [1, 0, 0, 0]
        let name: [UInt8] = [3, 0] + Array("Ada".utf8)
        let city: [UInt8] = [6, 0] + Array("London".utf8)

        XCTAssertEqual(try rawBytes(of: recordId), identifier + name + city)
    }

    func testTheStorageEngineNeverLearnsWhatAColumnIs() throws
    {
        let recordId = try table.insert(people.row(.integer(42), .text("Ada"), .text("London")))

        let asBytes = try rawBytes(of: recordId)
        let asRow = try table.row(at: recordId)

        XCTAssertEqual(asBytes.count, 4 + 2 + 3 + 2 + 6)
        XCTAssertEqual(asRow["name"], .text("Ada"))
    }

    func testEachRowTakesItsOwnSlotInOnePage() throws
    {
        let first = try table.insert(people.row(.integer(1), .text("Ada"), .text("London")))
        let second = try table.insert(people.row(.integer(2), .text("Alan"), .text("London")))

        XCTAssertEqual(first.page_id, second.page_id)
        XCTAssertEqual(first.slot_num, 0)
        XCTAssertEqual(second.slot_num, 1)
    }
}
