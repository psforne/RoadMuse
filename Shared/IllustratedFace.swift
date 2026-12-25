import SwiftUI

extension Theme {
    var color: Color {
        switch self {
        case .tech: return Color(rgb: 0x70E8F5)
        case .sweet: return Color(rgb: 0xFFB8D4)
        case .retro: return Color(rgb: 0xF6CD96)
        }
    }

    var canvas: Color {
        switch self {
        case .tech: return Color(rgb: 0x131C27)
        case .sweet: return Color(rgb: 0x492B47)
        case .retro: return Color(rgb: 0x3C3029)
        }
    }

    var numeralFont: Font.Design {
        switch self {
        case .tech: return .monospaced
        case .sweet: return .rounded
        case .retro: return .serif
        }
    }
}

struct IllustratedFace: View {
    let illustration: Illustration
    let design: Design
    let date: Date
    let size: CGFloat
    let appearance: CardAppearance

    private var accent: Color { appearance.accent(design.ink.accent) }
    private var calendar: Calendar { .road }
    private var days: Int { design.day.days(from: date) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if design.purpose != .illustration {
                readout
            }
            Artwork(name: illustration.asset, pixels: 520, fit: true, appearance: appearance)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            HStack(spacing: size * 0.038) {
                VStack(alignment: .leading, spacing: size * 0.022) {
                    Text(design.title).font(.system(size: size * 0.115, weight: .bold))
                    if !design.detail.isEmpty {
                        Text(design.detail).font(.system(size: size * 0.069, weight: .medium))
                            .foregroundStyle(.white.opacity(0.76))
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: design.motif.rawValue)
                    .font(.system(size: size * 0.109, weight: .semibold))
                    .foregroundStyle(accent)
                    .cardAccent(appearance)
            }
        }
        .lineLimit(1)
        .foregroundStyle(.white)
        .padding(size * 0.087)
        .frame(width: size, height: size)
    }

    private var readout: some View {
        HStack(alignment: .firstTextBaseline, spacing: size * 0.04) {
            Text(value)
                .font(.system(size: size * 0.21, weight: .bold, design: illustration.theme.numeralFont))
                .monospacedDigit()
            if !suffix.isEmpty {
                Text(suffix)
                    .font(.system(size: size * 0.076, weight: .semibold, design: .monospaced))
                    .foregroundStyle(accent)
                    .cardAccent(appearance)
            }
            Spacer(minLength: 0)
        }
    }

    private var value: String {
        switch design.purpose {
        case .clock:
            let time = calendar.dateComponents([.hour, .minute], from: date)
            return String(format: "%02d:%02d", time.hour ?? 0, time.minute ?? 0)
        case .calendar:
            return String(format: "%02d", Day(date).day)
        case .countdown:
            return days == 0 ? "今天" : String(abs(days))
        default:
            return ""
        }
    }

    private var suffix: String {
        switch design.purpose {
        case .clock:
            let day = Day(date)
            return String(format: "%02d/%02d", day.month, day.day)
        case .calendar:
            return "\(Day(date).month) 月"
        case .countdown:
            return days == 0 ? "" : (days > 0 ? "天后" : "天前")
        default:
            return ""
        }
    }
}
