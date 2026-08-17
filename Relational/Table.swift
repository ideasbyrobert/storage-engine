import Foundation
import PreRelational

public final class Table
{
    public let name: String
    public let schema: Schema

    private let file: DatabaseFile
    private let pageId: UInt32

    public init(name: String, schema: Schema, in file: DatabaseFile, onPage pageId: UInt32)
    {
        self.name = name
        self.schema = schema
        self.file = file
        self.pageId = pageId
    }

    @discardableResult
    public func insert(_ row: Row) throws -> RID
    {
        try file.appendRecord(try RowCodec.encode(row), toPage: pageId)
    }

    public func row(at recordId: RID) throws -> Row
    {
        try RowCodec.decode(try file.record(at: recordId), as: schema)
    }

    public func allRows() throws -> [Row]
    {
        try recordIdentifiers().map(row(at:))
    }

    public func rows(where columnName: String, equals wanted: Value) throws -> [Row]
    {
        try allRows().filter { $0[columnName] == wanted }
    }

    public func recordIdentifiers() -> [RID]
    {
        (0 ..< file.recordCount(inPage: pageId)).map
        {
            RID(page_id: pageId, slot_num: UInt16($0))
        }
    }
}
