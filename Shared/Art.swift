import SwiftUI
import WidgetKit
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
        case .rose: return Color(rgb: 0xFFB7D2)
        }
    }
    var foreground: Color { self == .ink ? .paper : Color(rgb: 0x122434) }
    var accent: Color { self == .ink ? .ember : color }
}

enum Art {
    private static let cache: NSCache<NSString, CGImage> = {
        let cache = NSCache<NSString, CGImage>()
        cache.totalCostLimit = 16 * 1024 * 1024
        return cache
    }()

    private static let monochromeCache: NSCache<CGImage, CGImage> = {
        let cache = NSCache<CGImage, CGImage>()
        cache.totalCostLimit = 8 * 1024 * 1024
        return cache
    }()

    /// Preserve the original alpha and encode the artwork's luminance as opacity.
    /// WidgetKit can then tint the same image mask used by the editor.
    static func monochrome(_ image: CGImage) -> CGImage? {
        if let mask = monochromeCache.object(forKey: image) { return mask }
        guard let context = CGContext(data: nil, width: image.width, height: image.height,
                                      bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue |
                                          CGBitmapInfo.byteOrder32Big.rawValue),
              let data = context.data else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let pixels = data.assumingMemoryBound(to: UInt8.self)
        for row in 0..<image.height {
            for column in 0..<image.width {
                let index = row * context.bytesPerRow + column * 4
                let red = Int(pixels[index])
                let green = Int(pixels[index + 1])
                let blue = Int(pixels[index + 2])
                let alpha = Int(pixels[index + 3])
                let luminance = (54 * red + 183 * green + 19 * blue) / 256
                let opacity = UInt8((88 * luminance + 12 * alpha) / 100)
                pixels[index] = opacity
                pixels[index + 1] = opacity
                pixels[index + 2] = opacity
                pixels[index + 3] = opacity
            }
        }
        guard let mask = context.makeImage() else { return nil }
        monochromeCache.setObject(mask, forKey: image, cost: mask.bytesPerRow * mask.height)
        return mask
    }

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
        cache.setObject(image, forKey: key, cost: image.bytesPerRow * image.height)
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
    var fit = false
    var appearance: CardAppearance = .color

    var body: some View {
        GeometryReader { proxy in
            if let cg = photo ?? Art.image(name, pixels: pixels) {
                if appearance.isMonochrome, let mask = Art.monochrome(cg) {
                    let source = Image(decorative: mask, scale: 1).resizable()
                    if appearance == .systemMonochrome, #available(iOS 18, macOS 15, *) {
                        sized(source.widgetAccentedRenderingMode(.accented), to: proxy.size)
                    } else {
                        sized(source, to: proxy.size).colorMultiply(appearance.accent(.white))
                    }
                } else if appearance.isMonochrome {
                    Image(systemName: "photo").foregroundStyle(appearance.accent(.white))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    sized(Image(decorative: cg, scale: 1).resizable(), to: proxy.size)
                }
            } else {
                Image(systemName: "photo").foregroundStyle(Color.mist)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }.accessibilityHidden(true)
    }

    private func sized<V: View>(_ image: V, to size: CGSize) -> some View {
        image.aspectRatio(contentMode: fit ? .fit : .fill)
            .frame(width: size.width, height: size.height)
            .clipped()
    }
}
