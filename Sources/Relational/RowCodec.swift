import Foundation

public enum RowCodec
{
    public enum Failure: Error
    {
        case rowDoesNotMatchSchema(Row)
        case recordEndedEarly(expecting: ColumnType)
    }

    public static func encode(_ row: Row) throws -> [UInt8]
    {
        guard row.matchesSchema else
        {
            throw Failure.rowDoesNotMatchSchema(row)
        }

        return row.values.flatMap(encoded)
    }

    public static func decode(_ bytes: [UInt8], as schema: Schema) throws -> Row
    {
        var reader = ByteReader(bytes)
        let values = try schema.columns.map { try reader.readValue(of: $0.type) }

        return Row(schema: schema, values: values)
    }
}

private extension RowCodec
{
    static func encoded(_ value: Value) -> [UInt8]
    {
        switch value
        {
        case let .integer(number):
            return littleEndianBytes(UInt32(bitPattern: number), width: 4)

        case let .text(characters):
            let utf8 = Array(characters.utf8)
            return littleEndianBytes(UInt32(utf8.count), width: 2) + utf8
        }
    }

    static func littleEndianBytes(_ value: UInt32, width: Int) -> [UInt8]
    {
        (0 ..< width).map { UInt8((value >> (8 * $0)) & 0xFF) }
    }
}

private struct ByteReader
{
    private let bytes: [UInt8]
    private var position = 0

    init(_ bytes: [UInt8])
    {
        self.bytes = bytes
    }

    mutating func readValue(of type: ColumnType) throws -> Value
    {
        switch type
        {
        case .integer:
            return .integer(Int32(bitPattern: try readLittleEndian(width: 4)))

        case .text:
            let length = Int(try readLittleEndian(width: 2))
            return .text(String(decoding: try read(length), as: UTF8.self))
        }
    }

    private mutating func readLittleEndian(width: Int) throws -> UInt32
    {
        try read(width).enumerated().reduce(0) { $0 | UInt32($1.element) << (8 * $1.offset) }
    }

    private mutating func read(_ count: Int) throws -> ArraySlice<UInt8>
    {
        guard position + count <= bytes.count else
        {
            throw RowCodec.Failure.recordEndedEarly(expecting: .text)
        }

        defer { position += count }

        return bytes[position ..< position + count]
    }
}
