import Foundation

enum CardStyle: String, Codable, CaseIterable, Identifiable {
    case gt, dial, tag, coast, plate, photo, countdown, summit, calendar, message
    case pulse, orbit, berry, cloud, desert, diner
    var id: String { rawValue }

    var label: String {
        switch self {
        case .pulse, .orbit, .berry, .cloud, .desert, .diner:
            return illustration?.title ?? "插画"
        case .tag: return "数字铭牌"
        case .gt: return "超跑时钟"
        case .dial: return "仪表日历"
        case .coast: return "海岸公路"
        case .summit: return "星夜露营"
        case .plate: return "复古车牌"
        case .countdown: return "旅行倒数"
        case .calendar: return "今日日期"
        case .photo: return "随行相片"
        case .message: return "出行寄语"
        }
    }

    var isScenic: Bool { self == .coast || self == .summit || self == .photo }
    var artwork: String? {
        switch self {
        case .coast: return "coast"
        case .summit: return "summit"
        case .photo: return "pup"
        default: return nil
        }
    }
}

enum Ink: String, Codable, CaseIterable, Identifiable {
    case orange, mint, sky, lilac, butter, ink, rose
    var id: String { rawValue }
    var name: String {
        switch self {
        case .orange: return "橘红"
        case .mint: return "薄荷"
        case .sky: return "天蓝"
        case .lilac: return "丁香"
        case .butter: return "奶油"
        case .ink: return "夜蓝"
        case .rose: return "莓粉"
        }
    }
}

enum Motif: String, CaseIterable, Codable, Identifiable {
    case wheel = "steeringwheel"
    case car = "car.side.fill"
    case sun = "sun.max.fill"
    case mountain = "mountain.2.fill"
    case love = "heart.fill"
    case plane = "airplane"
    var id: String { rawValue }
    var name: String {
        switch self {
        case .wheel: return "方向盘"
        case .car: return "汽车"
        case .sun: return "太阳"
        case .mountain: return "山峰"
        case .love: return "爱心"
        case .plane: return "飞机"
        }
    }
}

/// Keep a local civil date, so a saved anniversary survives time-zone changes.
struct Day: Codable, Equatable {
    var year: Int
    var month: Int
    var day: Int

    init(_ date: Date, calendar: Calendar = .road) {
        year = calendar.component(.year, from: date)
        month = calendar.component(.month, from: date)
        day = calendar.component(.day, from: date)
    }

    func date(in calendar: Calendar = .road) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? .now
    }

    func days(from now: Date, calendar: Calendar = .road) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: now),
                               to: calendar.startOfDay(for: date(in: calendar))).day ?? 0
    }

    var short: String { String(format: "%04d.%02d.%02d", year, month, day) }
}

extension Calendar {
    static var road: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .autoupdatingCurrent
        return calendar
    }
}

struct Design: Codable, Identifiable, Equatable {
    var id = UUID()
    var style: CardStyle
    var title: String
    var detail: String
    var ink: Ink
    var motif: Motif
    var day = Day(Calendar.road.date(byAdding: .day, value: 18, to: .now) ?? .now)
    var photo: UUID?
    var showText = true
    var illustratedLayout: CardPurpose?

    var purpose: CardPurpose {
        if style.illustration != nil,
           let illustratedLayout, CardPurpose.illustratedLayouts.contains(illustratedLayout) {
            return illustratedLayout
        }
        return style.purpose
    }
    var titleLimit: Int { (style == .plate || style == .tag) ? 9 : (style == .message ? 18 : 12) }
    var name: String { showText && !title.isEmpty ? title : style.label }

    static func sample(_ style: CardStyle) -> Design {
        switch style {
        case .pulse, .orbit, .berry, .cloud, .desert, .diner:
            return style.illustration?.sample ?? .sample(.gt)
        case .tag: return Design(style: style,title: "RM·001",detail: "NIGHT DRIVE",ink: .butter,motif: .wheel)
        case .gt: return Design(style: style,title: "GT  /  01",detail: "SPORT",ink: .butter,motif: .wheel)
        case .dial: return Design(style: style,title: "一路顺风",detail: "",ink: .sky,motif: .car)
        case .coast: return Design(style: style, title: "沿海慢行", detail: "PACIFIC DRIVE", ink: .butter, motif: .sun)
        case .summit: return Design(style: style, title: "去看星空", detail: "AFTER DARK", ink: .sky, motif: .mountain)
        case .plate: return Design(style: style, title: "RM·1986", detail: "CALIFORNIA", ink: .butter, motif: .car)
        case .photo: return Design(style: style, title: "最佳旅伴", detail: "CO-PILOT", ink: .butter, motif: .love)
        case .countdown: return Design(style: style, title: "下一次旅行", detail: "", ink: .orange, motif: .plane)
        case .calendar: return Design(style: style, title: "一路晴朗", detail: "", ink: .mint, motif: .sun)
        case .message: return Design(style: style, title: "慢慢开\n沿途有风景", detail: "TAKE IT EASY", ink: .ink, motif: .wheel)
        }
    }
}

struct Garage: Codable, Equatable {
    private(set) var designs: [Design] = []
    private(set) var activeID: UUID?
    var favorites: Set<CardStyle> = []
    var active: Design? { designs.first { $0.id == activeID } }

    mutating func save(_ design: Design) {
        designs.removeAll { $0.id == design.id }
        designs.insert(design, at: 0)
        activeID = design.id
    }

    mutating func select(_ id: UUID) {
        if designs.contains(where: { $0.id == id }) { activeID = id }
    }

    mutating func remove(_ id: UUID) {
        designs.removeAll { $0.id == id }
        if id == activeID { activeID = designs.first?.id }
    }
}

enum Moment: String, Codable, CaseIterable, Identifiable, Sendable {
    case connect, disconnect, arrive
    var id: String { rawValue }
    var name: String {
        switch self {
        case .connect: return "连接"
        case .disconnect: return "断开"
        case .arrive: return "到家"
        }
    }
    var condition: String {
        switch self {
        case .connect: return "CarPlay 连接时"
        case .disconnect: return "CarPlay 断开时"
        case .arrive: return "到达家庭地址时"
        }
    }
    var defaultTone: String {
        switch self {
        case .connect: return "aero"
        case .disconnect: return "latch"
        case .arrive: return "ignition"
        }
    }
}

struct Clip: Identifiable, Codable, Equatable {
    let id: String
    let title: String
    let file: String
    let duration: Double
    var imported: Bool { UUID(uuidString: id) != nil }
    static let presets = [
        Clip(id: "aero", title: "电光轻响", file: "aero.wav", duration: 1.8),
        Clip(id: "ignition", title: "点火开关", file: "ignition.wav", duration: 2.6),
        Clip(id: "latch", title: "车门落锁", file: "latch.wav", duration: 1.4)
    ]
}

struct SoundBoard: Codable, Equatable {
    var imports: [Clip] = []
    var selection: [String: String] = [:]
    var clips: [Clip] { Clip.presets + imports }
    func tone(_ moment: Moment) -> Clip {
        let id = selection[moment.rawValue] ?? moment.defaultTone
        return clips.first { $0.id == id } ?? Clip.presets.first { $0.id == moment.defaultTone } ?? Clip.presets[0]
    }
    mutating func remove(_ clip: Clip) {
        imports.removeAll { $0.id == clip.id }
        selection = selection.filter { $0.value != clip.id }
    }
}
