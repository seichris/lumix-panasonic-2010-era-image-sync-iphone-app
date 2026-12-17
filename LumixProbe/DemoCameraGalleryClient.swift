import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

actor DemoCameraGalleryClient: CameraGalleryClient {
    private var items: [LumixPhoto]

    init(total: Int = 25) {
        items = (0..<max(total, 0)).map(Self.photo)
    }

    func prepareForBrowsing() async throws -> Int { items.count }

    func supportsObjectRemoval() async -> Bool { true }

    func fetchCapabilities() async throws -> CameraCapabilities {
        let action = CameraContentAction(type: "delete", enabled: true, operatingSystem: nil,
                                         player: nil, playerFunctions: [])
        return CameraCapabilities(model: "Demo", version: nil, date: nil, entries: [
            CameraCapabilityEntry(mimeType: "image/jpeg", panasonicProfiles: ["CAM_ORG"], actions: [action]),
            CameraCapabilityEntry(mimeType: "application/octet-stream", panasonicProfiles: ["CAM_RAW"], actions: [action])
        ])
    }

    func removeFromCard(_ photo: LumixPhoto) async throws {
        guard let index = items.firstIndex(of: photo) else { throw CameraDeletion.Failure.changed }
        items.remove(at: index)
    }

    func browsePhotos(start: Int, count: Int) async throws -> LumixPhotoPage {
        let total = items.count
        let upperBound = min(total, start + count)
        let photos = start < upperBound ? Array(items[start..<upperBound]) : []
        return LumixPhotoPage(
            startIndex: start,
            numberReturned: photos.count,
            totalMatches: total,
            photos: photos
        )
    }

    func downloadJPEGData(_ resource: LumixResource) async throws -> Data {
        guard let data = Self.renderedJPEG(for: resource) else {
            throw DemoError.mediaUnavailable
        }
        return data
    }

    func download(_ resource: LumixResource) async throws -> URL {
        throw DemoError.mediaUnavailable
    }

    static func photos(_ count: Int) -> [LumixPhoto] {
        Array((0..<max(0, count)).map(Self.photo).reversed())
    }

    static func photo(_ index: Int) -> LumixPhoto {
        let sequence = String(format: "%04d", index + 1)
        let itemID = "DEMO-\(sequence)"
        let thumbnail = LumixResource(
            itemID: itemID,
            title: "Demo scene \(sequence)",
            url: URL(string: "http://192.168.54.1:50001/DT\(sequence).JPG")!,
            protocolInfo: "http-get:*:image/jpeg;PANASONIC.COM_PN=CAM_TN"
        )
        let original = LumixResource(
            itemID: itemID,
            title: "Demo scene \(sequence)",
            url: URL(string: "http://192.168.54.1:50001/DO\(sequence).JPG")!,
            protocolInfo: "http-get:*:image/jpeg;PANASONIC.COM_PN=CAM_ORG"
        )
        let raw = LumixResource(
            itemID: itemID,
            title: "Demo scene \(sequence)",
            url: URL(string: "http://192.168.54.1:50001/DO\(sequence).RW2")!,
            protocolInfo: "http-get:*:application/octet-stream;PANASONIC.COM_PN=CAM_RAW"
        )
        return LumixPhoto(
            itemID: itemID,
            title: "Demo scene \(sequence)",
            resources: [thumbnail, original, raw].map { resource in
                var copy = resource
                copy.allowsObjectRemoval = true
                return copy
            }
        )
    }

    /// Generates deterministic, clearly synthetic scenery for UI tests and App Store captures.
    /// No camera-roll or camera-card content is ever read by the fixture. CoreGraphics
    /// draws it, so the iPhone and Mac demo cameras show the same pictures.
    private static func renderedJPEG(for resource: LumixResource) -> Data? {
        let sequence = resource.itemID
            .flatMap { Int($0.split(separator: "-").last ?? "1") } ?? 1
        let index = max(0, sequence - 1)
        let size = CGSize(width: 1_200, height: 900)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8,
            bytesPerRow: 0, space: colorSpace, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return nil }
        // Draw top-down, as UIKit did.
        context.translateBy(x: 0, y: size.height)
        context.scaleBy(x: 1, y: -1)

        let hue = CGFloat((index * 37) % 360) / 360
        let skyTop = color(hue: hue, saturation: 0.38, brightness: 0.98)
        let skyBottom = color(hue: (hue + 0.12).truncatingRemainder(dividingBy: 1), saturation: 0.58, brightness: 0.72)
        let gradient = CGGradient(colorsSpace: colorSpace, colors: [skyTop, skyBottom] as CFArray, locations: [0, 1])!
        context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: size.height), options: [])

        let sunX = CGFloat(150 + ((index * 173) % 820))
        let sunY = CGFloat(130 + ((index * 61) % 220))
        context.setFillColor(color(hue: 0, saturation: 0, brightness: 1, alpha: 0.82))
        context.fillEllipse(in: CGRect(x: sunX, y: sunY, width: 150, height: 150))

        for layer in 0..<3 {
            let baseline = CGFloat(500 + (layer * 110))
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 0, y: size.height))
            path.addLine(to: CGPoint(x: 0, y: baseline))

            let step = size.width / 4
            for peak in 0...4 {
                let x = CGFloat(peak) * step
                let offset = CGFloat((index * 47 + layer * 83 + peak * 97) % 170)
                path.addLine(to: CGPoint(x: x, y: baseline - 80 - offset))
            }

            path.addLine(to: CGPoint(x: size.width, y: size.height))
            path.closeSubpath()
            let brightness = CGFloat(0.48 - (Double(layer) * 0.09))
            context.setFillColor(color(hue: (hue + 0.35).truncatingRemainder(dividingBy: 1),
                                       saturation: 0.45, brightness: brightness))
            context.addPath(path)
            context.fillPath()
        }

        let foreground = CGRect(x: 0, y: 760, width: size.width, height: 140)
        context.setFillColor(color(hue: (hue + 0.52).truncatingRemainder(dividingBy: 1),
                                   saturation: 0.5, brightness: 0.23))
        context.fill(foreground)

        context.setStrokeColor(color(hue: 0, saturation: 0, brightness: 1, alpha: 0.32))
        context.setLineWidth(8)
        for line in 0..<4 {
            let y = CGFloat(790 + (line * 28))
            context.move(to: CGPoint(x: CGFloat((index * 29 + line * 71) % 180), y: y))
            context.addLine(to: CGPoint(x: size.width - CGFloat((index * 19 + line * 53) % 210), y: y))
            context.strokePath()
        }

        guard let image = context.makeImage() else { return nil }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil)
        else { return nil }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.9] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }

    /// An sRGB-like device color from hue, saturation, and brightness, as `UIColor(hue:…)` made it.
    private static func color(hue: CGFloat, saturation: CGFloat, brightness: CGFloat, alpha: CGFloat = 1) -> CGColor {
        let sector = (hue * 6).truncatingRemainder(dividingBy: 6)
        let chroma = brightness * saturation
        let x = chroma * (1 - abs(sector.truncatingRemainder(dividingBy: 2) - 1))
        let (red, green, blue): (CGFloat, CGFloat, CGFloat)
        switch Int(sector) {
        case 0: (red, green, blue) = (chroma, x, 0)
        case 1: (red, green, blue) = (x, chroma, 0)
        case 2: (red, green, blue) = (0, chroma, x)
        case 3: (red, green, blue) = (0, x, chroma)
        case 4: (red, green, blue) = (x, 0, chroma)
        default: (red, green, blue) = (chroma, 0, x)
        }
        let match = brightness - chroma
        return CGColor(colorSpace: CGColorSpaceCreateDeviceRGB(),
                       components: [red + match, green + match, blue + match, alpha])!
    }

    private enum DemoError: LocalizedError {
        case mediaUnavailable

        var errorDescription: String? { "Demo media is intentionally unavailable." }
    }
}
