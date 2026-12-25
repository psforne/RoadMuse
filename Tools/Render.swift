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
        try render(EditorView(draft: .sample(.gt), saved: {}), "Editor", studio)
        try render(RootView(), "Compact", studio, w: 320, h: 620)
        let samples: [CardStyle] = [.gt,.dial,.tag,.coast,.photo,.countdown,.calendar,.summit,.plate,.message]
        try render(VStack(spacing: 12) {
            ForEach(samples) { style in
                HStack(spacing: 12) {
                    CardFace(design: .sample(style)).squareTile()
                    CardFace(design: .sample(style), drawBackground: false, transparent: true)
                        .background(Color.surface).squareTile()
                }.frame(height: 140)
            }
        }, "Cards", studio, w: 314, h: 1530)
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
