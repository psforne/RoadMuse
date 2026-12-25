import SwiftUI
import WidgetKit

/// Shared by WidgetKit and the editor so background removal uses the same layout.
enum CardAppearance {
    case color, carPlay, systemMonochrome, glassPreview, tintPreview

    var removesBackground: Bool { self != .color }
    var isMonochrome: Bool { self != .color && self != .carPlay }

    func accent(_ color: Color) -> Color {
        switch self {
        case .glassPreview, .systemMonochrome: return .white
        case .tintPreview: return Color(rgb: 0xBCDAFF)
        case .color, .carPlay: return color
        }
    }
}

extension View {
    func cardAccent(_ appearance: CardAppearance) -> some View {
        widgetAccentable(appearance == .systemMonochrome)
    }
}
