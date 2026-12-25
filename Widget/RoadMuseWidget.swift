import SwiftUI
import WidgetKit
import AppIntents

struct SavedCard: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "路映作品"
    static var defaultQuery = CardQuery()
    let id: String
    let title: String
    let style: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(title)", subtitle: "\(style)")
    }

    init(_ design: Design) {
        id = design.id.uuidString
        title = design.name.replacingOccurrences(of: "\n", with: " ")
        style = design.style.label
    }
}

struct CardQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [SavedCard] {
        let all = try await suggestedEntities()
        return identifiers.compactMap { id in all.first { $0.id == id } }
    }
    func suggestedEntities() async throws -> [SavedCard] {
        try Disk.shared().loadGarage().designs.map(SavedCard.init)
    }
}

struct ChooseCard: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "选择路映作品"
    static var description = IntentDescription("留空时跟随应用内的当前作品。")
    @Parameter(title: "固定作品") var card: SavedCard?
}

struct CardEntry: TimelineEntry {
    let date: Date
    let design: Design
    let photo: CGImage?
    var error = false
}

struct CardProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> CardEntry {
        CardEntry(date: .now, design: .sample(.gt), photo: nil)
    }

    private func load(_ configuration: ChooseCard) -> CardEntry {
        Self.entry(disk: try? Disk.shared(), pinnedID: configuration.card?.id)
    }

    static func entry(disk: Disk?, pinnedID: String?, now: Date = .now) -> CardEntry {
        do {
            guard let disk else { throw RoadError.missingGroup }
            let garage = try disk.loadGarage()
            let card = garage.designs.first { $0.id.uuidString == pinnedID }
                ?? garage.active ?? .sample(.gt)
            let image = Art.decode(disk.photo(card.photo))
            return CardEntry(date: now, design: card, photo: image, error: card.photo != nil && image == nil)
        } catch {
            return CardEntry(date: now, design: .sample(.gt), photo: nil, error: true)
        }
    }

    func snapshot(for configuration: ChooseCard, in context: Context) async -> CardEntry {
        context.isPreview ? placeholder(in: context) : load(configuration)
    }

    func timeline(for configuration: ChooseCard, in context: Context) async -> Timeline<CardEntry> {
        Self.schedule(load(configuration))
    }

    static func schedule(_ current: CardEntry, calendar: Calendar = .road) -> Timeline<CardEntry> {
        if current.error {
            return Timeline(entries: [current], policy: .after(current.date.addingTimeInterval(900)))
        }
        if current.design.purpose == .clock {
            let base = calendar.dateInterval(of: .minute, for: current.date)?.start ?? current.date
            let next = (1...60).map { CardEntry(date: base.addingTimeInterval(Double($0)*60), design: current.design, photo: nil) }
            return Timeline(entries: [current] + next, policy: .atEnd)
        }
        guard current.design.purpose.usesDate else {
            return Timeline(entries: [current], policy: .never)
        }
        let start = calendar.startOfDay(for: current.date)
        let upcoming = (1...7).compactMap { offset -> CardEntry? in
            guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            return CardEntry(date: date, design: current.design, photo: nil)
        }
        return Timeline(entries: [current] + upcoming, policy: .atEnd)
    }
}

struct WidgetFace: View {
    @Environment(\.showsWidgetContainerBackground) private var hasBackground
    @Environment(\.widgetRenderingMode) private var renderingMode
    var entry: CardEntry

    private var appearance: CardAppearance {
        switch renderingMode {
        case .accented, .vibrant: return .systemMonochrome
        default: return hasBackground ? .color : .carPlay
        }
    }

    var body: some View {
        Group {
            if entry.error {
                VStack(spacing: 8) {
                    Image(systemName: "exclamationmark.circle").font(.title)
                    Text("暂时无法读取作品").font(.headline)
                }.foregroundStyle(.white).padding()
            } else {
                CardFace(design: entry.design, photo: entry.photo, date: entry.date,
                         drawBackground: false, appearance: appearance, live: false)
            }
        }
        .containerBackground(for: .widget) { entry.error ? Color.night : entry.design.background }
    }
}

#if !ROADMUSE_TESTS
@main
#endif
struct RoadMuseWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: Disk.kind, intent: ChooseCard.self, provider: CardProvider()) { entry in
            WidgetFace(entry: entry)
        }
        .configurationDisplayName("路映随行卡")
        .description("显示当前作品，或为这个小组件固定一张卡片。")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
        .containerBackgroundRemovable()
    }
}
