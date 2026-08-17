import Foundation

enum PageLayout
{
    static let pageSize: off_t = 8192
    static let headerSize: off_t = 96
    static let slotSize: off_t = 4

    static func startOfPage(_ pageId: UInt32) -> off_t
    {
        off_t(pageId) * pageSize
    }

    static func startOfSlot(_ slotNumber: off_t) -> off_t
    {
        pageSize - (slotNumber + 1) * slotSize
    }
}

enum HeaderField: CaseIterable, CustomStringConvertible
{
    case pageId
    case lsn
    case slotCount
    case freeSpaceOffset
    case slotArrayOffset

    var offset: off_t
    {
        switch self
        {
        case .pageId:          return 0
        case .lsn:             return 4
        case .slotCount:       return 8
        case .freeSpaceOffset: return 10
        case .slotArrayOffset: return 12
        }
    }

    var width: Int
    {
        switch self
        {
        case .pageId, .lsn:
            return 4
        case .slotCount, .freeSpaceOffset, .slotArrayOffset:
            return 2
        }
    }

    var description: String
    {
        switch self
        {
        case .pageId:          return "page_id"
        case .lsn:             return "lsn"
        case .slotCount:       return "slot_count"
        case .freeSpaceOffset: return "free_space_offset"
        case .slotArrayOffset: return "slot_array_offset"
        }
    }
}

extension String
{
    var sizeOnDisk: UInt16
    {
        UInt16(utf8.count + 1)
    }

    var nullTerminatedBytes: [UInt8]
    {
        Array(utf8) + [0]
    }
}

extension UInt32
{
    func littleEndianBytes(width: Int) -> [UInt8]
    {
        (0 ..< width).map { UInt8((self >> (8 * $0)) & 0xFF) }
    }
}
