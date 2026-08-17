import Foundation
import PreRelational
import Relational
import XCTest

class RelationalTestCase: XCTestCase
{
    let people = Schema(Column("id", .integer),
                        Column("name", .text),
                        Column("city", .text))

    private var databasePath = ""
    private var file: DatabaseFile!

    var table: Table!

    override func setUpWithError() throws
    {
        databasePath = URL.temporaryDirectory
            .appending(path: "relational-\(UUID().uuidString).db")
            .path(percentEncoded: false)

        file = try DatabaseFile(path: databasePath)
        table = Table(name: "people", schema: people, in: file, onPage: 0)
    }

    override func tearDownWithError() throws
    {
        file?.close()
        unlink(databasePath)

        file = nil
        table = nil
    }

    func rawBytes(of recordId: RID) throws -> [UInt8]
    {
        try file.record(at: recordId)
    }
}
