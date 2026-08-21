import Foundation
import PreRelational
import XCTest

final class UnionSharedStorageTests: XCTestCase
{
    func testEveryUnionMemberIsADifferentNameForTheSameBytes() throws
    {
        var page = Page()
        page_init(&page, 0xA1B2_C3D4)

        let sizeOfTheTypedMember = MemoryLayout<PageHeader>.size + (Int(PAGE_SIZE) - Int(PAGE_HEADER_SIZE))
        let sizeOfTheRawMember = Int(PAGE_SIZE)

        XCTAssertEqual(sizeOfTheTypedMember, sizeOfTheRawMember)
        XCTAssertEqual(MemoryLayout<Page>.size, sizeOfTheRawMember)
        XCTAssertNotEqual(MemoryLayout<Page>.size, sizeOfTheTypedMember + sizeOfTheRawMember)

        let bytesOfTheHeaderMember = withUnsafeBytes(of: page.header) { Array($0) }
        let leadingBytesOfTheUnion = withUnsafeBytes(of: page) { Array($0[0 ..< Int(PAGE_HEADER_SIZE)]) }

        XCTAssertEqual(bytesOfTheHeaderMember, leadingBytesOfTheUnion)
        XCTAssertEqual(Array(leadingBytesOfTheUnion[0 ..< 4]), [0xD4, 0xC3, 0xB2, 0xA1])

        withUnsafeMutableBytes(of: &page) { $0[0] = 0xFF }

        XCTAssertEqual(page.header.page_id, 0xA1B2_C3FF)

        page.header.page_id = 0x0403_0201

        XCTAssertEqual(withUnsafeBytes(of: page) { Array($0[0 ..< 4]) }, [0x01, 0x02, 0x03, 0x04])

        let firstPayloadByteInRawCoordinates = Int(PAGE_HEADER_SIZE)

        withUnsafeMutableBytes(of: &page) { $0[firstPayloadByteInRawCoordinates] = 0x7E }

        XCTAssertEqual(withUnsafeBytes(of: page) { $0[firstPayloadByteInRawCoordinates] }, 0x7E)
        XCTAssertEqual(page.header.page_id, 0x0403_0201)
        XCTAssertEqual(page.header.slot_array_offset, UInt16(PAGE_SIZE))
    }
}
