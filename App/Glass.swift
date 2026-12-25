import SwiftUI

private struct RoadGlass<S: Shape>: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let shape: S
    let interactive: Bool

    func body(content: Content) -> some View {
        if reduceTransparency {
            content.background(Color.surface, in: shape)
                .overlay { shape.stroke(.white.opacity(0.20)).allowsHitTesting(false) }
        } else if #available(iOS 26, macOS 26, *) {
            content.glassEffect(.regular.interactive(interactive), in: shape)
        } else {
            content.background(.regularMaterial, in: shape)
                .overlay { shape.stroke(.white.opacity(0.14)).allowsHitTesting(false) }
        }
    }
}

extension View {
    func roadGlass<S: Shape>(in shape: S, interactive: Bool = false) -> some View {
        modifier(RoadGlass(shape: shape, interactive: interactive))
    }
}

struct GlassPreviewBackdrop: View {
    let tinted: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: 22)
            .fill(
                LinearGradient(colors: tinted ? [Color(rgb: 0x3A537D), Color(rgb: 0x152742)] :
                                [Color(rgb: 0x303C63), Color(rgb: 0x415F72), Color(rgb: 0x45324F)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 22)
                    .strokeBorder(LinearGradient(colors: [.white.opacity(0.42), .white.opacity(0.08), .white.opacity(0.25)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
            }
            .accessibilityHidden(true)
    }
}
