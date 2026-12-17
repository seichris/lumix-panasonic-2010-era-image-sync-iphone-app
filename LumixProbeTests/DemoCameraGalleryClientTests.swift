import ImageIO
import XCTest
@testable import GM1Sync

final class DemoCameraGalleryClientTests: XCTestCase {
    func testFixtureRendersOpaqueSyntheticJPEGs() async throws {
        let client = DemoCameraGalleryClient(total: 2)
        let first = try XCTUnwrap(DemoCameraGalleryClient.photo(0).thumbnailResource)
        let second = try XCTUnwrap(DemoCameraGalleryClient.photo(1).thumbnailResource)

        let firstData = try await client.downloadJPEGData(first)
        let secondData = try await client.downloadJPEGData(second)

        XCTAssertEqual(Array(firstData.prefix(2)), [0xFF, 0xD8])
        XCTAssertEqual(Array(secondData.prefix(2)), [0xFF, 0xD8])
        XCTAssertNotEqual(firstData, secondData)

        // The same CoreGraphics drawing serves the iPhone and Mac demo cameras.
        let source = try XCTUnwrap(CGImageSourceCreateWithData(firstData as CFData, nil))
        let image = try XCTUnwrap(CGImageSourceCreateImageAtIndex(source, 0, nil))
        XCTAssertEqual(image.width, 1_200)
        XCTAssertEqual(image.height, 900)
        XCTAssertTrue([.none, .noneSkipFirst, .noneSkipLast].contains(image.alphaInfo))
    }
}
