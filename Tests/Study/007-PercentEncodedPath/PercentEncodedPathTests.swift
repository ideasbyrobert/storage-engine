import Foundation
import PreRelational
import XCTest

final class PercentEncodedPathTests: XCTestCase
{
    func testDiskOpenReadsPercentEscapesAsLiteralBytesRatherThanAsASpace() throws
    {
        let url = URL.temporaryDirectory
            .appending(path: "expo percent \(UUID().uuidString).db")

        let decodedPath = url.path(percentEncoded: false)
        let encodedPath = url.path(percentEncoded: true)

        XCTAssertNotEqual(decodedPath, encodedPath)
        XCTAssertTrue(decodedPath.contains(" "))
        XCTAssertTrue(encodedPath.contains("%20"))

        let descriptor = decodedPath.withCString { disk_open($0) }

        defer
        {
            disk_close(descriptor)
            unlink(decodedPath)
        }

        XCTAssertGreaterThanOrEqual(descriptor, 0)
        XCTAssertTrue(FileManager.default.fileExists(atPath: decodedPath))
        XCTAssertFalse(FileManager.default.fileExists(atPath: encodedPath))
    }
}
