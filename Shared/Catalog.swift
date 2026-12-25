import Foundation

enum Theme: String, CaseIterable, Identifiable {
    case tech, sweet, retro

    var id: Self { self }

    var title: String {
        switch self {
        case .tech: return "科技"
        case .sweet: return "甜美"
        case .retro: return "复古"
        }
    }

    var symbol: String {
        switch self {
        case .tech: return "bolt"
        case .sweet: return "heart"
        case .retro: return "steeringwheel"
        }
    }
}

enum CardPurpose: String, Codable, CaseIterable, Identifiable {
    case illustration, clock, calendar, countdown, plate, photo, quote

    var id: Self { self }

    var title: String {
        switch self {
        case .illustration: return "插画"
        case .clock: return "时钟"
        case .calendar: return "日历"
        case .countdown: return "倒数"
        case .plate: return "铭牌"
        case .photo: return "照片"
        case .quote: return "寄语"
        }
    }

    static let illustratedLayouts: [Self] = [.illustration, .clock, .calendar, .countdown]

    var usesDate: Bool { self == .calendar || self == .countdown }
}

struct Illustration {
    let style: CardStyle
    let title: String
    let asset: String
    let theme: Theme
    let purpose: CardPurpose
    let ink: Ink
    let motif: Motif

    var sample: Design {
        Design(style: style, title: title, detail: "", ink: ink, motif: motif)
    }

    static let all: [Self] = [
        .init(style: .pulse, title: "电光巡航", asset: "pulse", theme: .tech, purpose: .clock, ink: .sky, motif: .wheel),
        .init(style: .orbit, title: "紫电机车", asset: "orbit", theme: .tech, purpose: .illustration, ink: .lilac, motif: .wheel),
        .init(style: .berry, title: "草莓出逃", asset: "berry", theme: .sweet, purpose: .calendar, ink: .rose, motif: .love),
        .init(style: .cloud, title: "奶油旅行", asset: "cloud", theme: .sweet, purpose: .countdown, ink: .lilac, motif: .love),
        .init(style: .desert, title: "荒野公路", asset: "desert", theme: .retro, purpose: .illustration, ink: .orange, motif: .mountain),
        .init(style: .diner, title: "薄荷敞篷", asset: "diner", theme: .retro, purpose: .clock, ink: .mint, motif: .sun)
    ]
}

extension CardStyle {
    var illustration: Illustration? { Illustration.all.first { $0.style == self } }

    var theme: Theme? {
        if let illustration { return illustration.theme }
        switch self {
        case .gt, .dial, .tag: return .tech
        case .coast, .summit, .plate: return .retro
        default: return nil
        }
    }

    var purpose: CardPurpose {
        if let illustration { return illustration.purpose }
        switch self {
        case .gt: return .clock
        case .dial, .calendar: return .calendar
        case .countdown: return .countdown
        case .tag, .plate: return .plate
        case .photo: return .photo
        case .message: return .quote
        default: return .illustration
        }
    }
}
