import SwiftUI
import AppKit

@main
struct Render {
    @MainActor static func main() throws {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.accessory)
        NSApp.appearance = NSAppearance(named: .darkAqua)
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("RoadMuseRender-\(UUID())")
        defer { try? FileManager.default.removeItem(at: folder) }
        let studio = Studio(storage: Disk(root: folder))
        try studio.save(.sample(.gt), newPhoto: nil)
        try studio.save(.sample(.plate), newPhoto: nil)
        try render(RootView(), "Home", studio)
        try render(RootView(tab: .sound), "Sounds", studio)
        try render(RootView(tab: .garage), "Library", studio)
        try render(EditorView(draft: .sample(.pulse), saved: {}), "Editor", studio)
        try render(RootView(), "Compact", studio, w: 320, h: 620)
        try render(illustrationSheet, "Illustrations", studio, w: 706, h: 720)
        let samples = CardStyle.allCases
        try render(VStack(spacing: 12) {
            ForEach(samples) { style in
                HStack(spacing: 12) {
                    CardFace(design: .sample(style)).squareTile()
                    CardFace(design: .sample(style), drawBackground: false, appearance: .glassPreview, live: false)
                        .background(Color.surface).squareTile()
                }.frame(height: 140)
            }
        }, "Cards", studio, w: 314, h: 153 * samples.count)
    }

    private static var illustrationSheet: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("路映插画系列").font(.system(size: 31, weight: .heavy))
            Text("每组左侧保留彩色，右侧模拟系统玻璃外观")
                .font(.system(size: 14)).foregroundStyle(Color.mist)
            ForEach(Theme.allCases) { theme in
                VStack(alignment: .leading, spacing: 8) {
                    Label(theme.title, systemImage: theme.symbol)
                        .font(.system(size: 18, weight: .bold)).foregroundStyle(theme.color)
                    HStack(spacing: 20) {
                        ForEach(Illustration.all.filter { $0.theme == theme }, id: \.style) { illustration in
                            HStack(spacing: 9) {
                                preview(illustration, appearance: .color)
                                preview(illustration, appearance: .glassPreview)
                            }
                        }
                    }
                }
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(23)
    }

    private static func preview(_ illustration: Illustration, appearance: CardAppearance) -> some View {
        CardFace(design: illustration.sample, appearance: appearance, live: false)
            .frame(width: 150, height: 150)
            .background {
                if appearance == .glassPreview { GlassPreviewBackdrop(tinted: false) }
            }
            .clipShape(.rect(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(.white.opacity(0.14)))
    }

    @MainActor static func render<V: View>(_ content: V, _ name: String, _ studio: Studio, w: Int = 390, h: Int = 790) throws {
        let rect = NSRect(x: 0, y: 0, width: w, height: h)
        let screen = content.environmentObject(studio)
            .environment(\.locale, Locale(identifier: "zh_CN")).environment(\.colorScheme, .dark)
            .foregroundStyle(.white).tint(Color.ember).buttonStyle(.plain)
            .frame(width: CGFloat(w), height: CGFloat(h)).background(Color.night)
        let view = NSHostingView(rootView: screen)
        let window = NSWindow(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = view
        view.frame = rect
        window.layoutIfNeeded()
        view.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.22))
        guard let image = view.bitmapImageRepForCachingDisplay(in: rect) else { fatalError("Cannot render") }
        view.cacheDisplay(in: rect, to: image)
        let data = image.representation(using: .png, properties: [:])!
        let path = URL(fileURLWithPath: "Preview/\(name).png")
        try data.write(to: path)
        print("Rendered \(name) \(image.pixelsWide)×\(image.pixelsHigh)")
        window.orderOut(nil)
    }
}
