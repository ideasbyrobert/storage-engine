import Relational
import XCTest

final class TableTests: RelationalTestCase
{
    func testInsertedRowComesBackWhole() throws
    {
        let ada = people.row(.integer(1), .text("Ada"), .text("London"))

        let recordId = try table.insert(ada)

        XCTAssertEqual(try table.row(at: recordId), ada)
    }

    func testColumnsAreReachableByName() throws
    {
        let recordId = try table.insert(people.row(.integer(7), .text("Grace"), .text("New York")))

        let grace = try table.row(at: recordId)

        XCTAssertEqual(grace["id"], .integer(7))
        XCTAssertEqual(grace["name"], .text("Grace"))
        XCTAssertEqual(grace["city"], .text("New York"))
    }

    func testUnknownColumnNameYieldsNothing() throws
    {
        let recordId = try table.insert(people.row(.integer(1), .text("Ada"), .text("London")))

        XCTAssertNil(try table.row(at: recordId)["salary"])
    }

    func testEveryInsertedRowIsScannable() throws
    {
        try table.insert(people.row(.integer(1), .text("Ada"), .text("London")))
        try table.insert(people.row(.integer(2), .text("Alan"), .text("London")))
        try table.insert(people.row(.integer(3), .text("Grace"), .text("New York")))

        XCTAssertEqual(try table.allRows().count, 3)
    }

    func testSelectKeepsOnlyMatchingRows() throws
    {
        try table.insert(people.row(.integer(1), .text("Ada"), .text("London")))
        try table.insert(people.row(.integer(2), .text("Alan"), .text("London")))
        try table.insert(people.row(.integer(3), .text("Grace"), .text("New York")))

        let londoners = try table.rows(where: "city", equals: .text("London"))

        XCTAssertEqual(londoners.map { $0["name"] }, [.text("Ada"), .text("Alan")])
    }

    func testRowWhoseValuesContradictTheSchemaIsRefused() throws
    {
        let wrong = Row(schema: people, values: [.text("1"), .text("Ada"), .text("London")])

        XCTAssertThrowsError(try table.insert(wrong))
    }
}
