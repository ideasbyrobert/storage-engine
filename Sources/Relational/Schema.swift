import Foundation

public enum ColumnType: Equatable, Sendable
{
    case integer
    case text
}

public struct Column: Equatable, Sendable
{
    public let name: String
    public let type: ColumnType

    public init(_ name: String, _ type: ColumnType)
    {
        self.name = name
        self.type = type
    }
}

public struct Schema: Equatable, Sendable
{
    public let columns: [Column]

    public init(_ columns: Column...)
    {
        self.columns = columns
    }

    public func indexOfColumn(named name: String) -> Int?
    {
        columns.firstIndex { $0.name == name }
    }

    public func row(_ values: Value...) -> Row
    {
        Row(schema: self, values: values)
    }
}

public enum Value: Equatable, Sendable
{
    case integer(Int32)
    case text(String)

    public var type: ColumnType
    {
        switch self
        {
        case .integer: return .integer
        case .text:    return .text
        }
    }
}

public struct Row: Equatable, Sendable
{
    public let schema: Schema
    public let values: [Value]

    public init(schema: Schema, values: [Value])
    {
        self.schema = schema
        self.values = values
    }

    public subscript(columnName: String) -> Value?
    {
        guard let index = schema.indexOfColumn(named: columnName) else
        {
            return nil
        }

        return values[index]
    }

    public var matchesSchema: Bool
    {
        values.count == schema.columns.count
            && zip(values, schema.columns).allSatisfy { $0.type == $1.type }
    }
}
