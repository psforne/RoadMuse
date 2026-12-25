import SwiftUI
import ImageIO
import UniformTypeIdentifiers

extension Color {
    init(rgb hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 255) / 255,
                  green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255, opacity: 1)
    }
    static let ember = Color(rgb: 0xFFCE16)
    static let night = Color(rgb: 0x080A0F)
    static let surface = Color(rgb: 0x181D26)
    static let mist = Color(rgb: 0xA8AFB8)
    static let paper = Color(rgb: 0xFFF2D8)
}

extension Ink {
    var color: Color {
        switch self {
        case .orange: return Color(rgb: 0xFF8049)
        case .mint: return Color(rgb: 0xACE2C6)
        case .sky: return Color(rgb: 0xA4D4FB)
        case .lilac: return Color(rgb: 0xCDBDF8)
        case .butter: return .paper
        case .ink: return Color(rgb: 0x193247)
        }
    }
    var foreground: Color { self == .ink ? .paper : Color(rgb: 0x122434) }
    var accent: Color { self == .ink ? .ember : color }
}

enum Art {
    private static let cache = NSCache<NSString, CGImage>()

    static func thumbnail(_ source: CGImageSource, pixels: Int) -> CGImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: pixels,
            kCGImageSourceShouldCacheImmediately: true
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    static func image(_ name: String, pixels: Int = 600) -> CGImage? {
        let key = "\(name)-\(pixels)" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        guard let url = Bundle.main.url(forResource: name, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = thumbnail(source, pixels: pixels) else { return nil }
        cache.setObject(image, forKey: key)
        return image
    }

    static func decode(_ data: Data?) -> CGImage? {
        guard let data, let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return thumbnail(source, pixels: 640)
    }

    /// Decode a single frame, apply EXIF orientation, center crop and re-encode without source metadata.
    static func prepare(_ data: Data) throws -> Data {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = thumbnail(source, pixels: 1600) else { throw RoadError.unreadablePhoto }
        let side = min(image.width, image.height)
        let box = CGRect(x: (image.width - side) / 2, y: (image.height - side) / 2, width: side, height: side)
        let size = min(640, side)
        guard let crop = image.cropping(to: box),
              let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                                  bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
            throw RoadError.unreadablePhoto
        }
        ctx.interpolationQuality = .high
        ctx.draw(crop, in: CGRect(x: 0, y: 0, width: size, height: size))
        let bytes = NSMutableData()
        guard let output = ctx.makeImage(),
              let dest = CGImageDestinationCreateWithData(bytes, UTType.jpeg.identifier as CFString, 1, nil)
        else { throw RoadError.unreadablePhoto }
        CGImageDestinationAddImage(dest, output, [kCGImageDestinationLossyCompressionQuality: 0.88] as CFDictionary)
        guard CGImageDestinationFinalize(dest) else { throw RoadError.unreadablePhoto }
        return bytes as Data
    }
}

struct Artwork: View {
    let name: String
    var photo: CGImage? = nil
    var pixels = 600
    var body: some View {
        GeometryReader { proxy in
            if let cg = photo ?? Art.image(name, pixels: pixels) {
                Image(decorative: cg, scale: 1)
                    .resizable().scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
            } else {
                Color.surface.overlay(Image(systemName: "photo").foregroundStyle(Color.mist))
            }
        }
    }
}
