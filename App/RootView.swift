import SwiftUI

enum SectionTab: String, CaseIterable, Identifiable {
    case browse = "小组件", sound = "提示音", garage = "我的作品"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .browse: return "square.grid.2x2.fill"
        case .sound: return "waveform"
        case .garage: return "rectangle.stack.fill"
        }
    }
}

enum Panel: Identifiable {
    case edit(Design), help(Moment?)
    var id: String {
        switch self {
        case .edit(let card): return card.id.uuidString
        case .help(let moment): return moment?.rawValue ?? "guide"
        }
    }
}

struct RootView: View {
    @EnvironmentObject var studio: Studio
    @State var tab: SectionTab = .browse
    @State private var panel: Panel?
    @State private var moment: Moment = .connect
    @State private var group: CollectionGroup = .all
    @State private var today = Day(.now)
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        navigation
        .background(Color.night.ignoresSafeArea())
        .foregroundStyle(.white)
        .buttonStyle(.plain)
        .sheet(item: $panel) { item in
            Group {
                switch item {
                case .edit(let draft):
                    EditorView(draft: draft) { tab = .garage; panel = nil }
                case .help(let selected):
                    GuideView(moment: selected)
                }
            }
            #if os(macOS)
            .frame(width: 380, height: 610)
            #else
            .presentationDragIndicator(.visible)
            #endif
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .presentationBackground(Color.night)
            .environmentObject(studio)
        }
        .alert("路映", isPresented: Binding(get: { studio.problem != nil },
                                         set: { if !$0 { studio.problem = nil } })) {
            Button("知道了") { studio.problem = nil }
        } message: { Text(studio.problem ?? "") }
        .onChange(of: tab) { oldTab, _ in
            if oldTab == .sound { studio.stop() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { studio.stop() }
            if phase == .active { today = Day(.now) }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            today = Day(.now)
        }
        .tint(Color.ember)
        .preferredColorScheme(.dark)
        .environment(\.locale, Locale(identifier: "zh_CN"))
    }

    @ViewBuilder private var navigation: some View {
        #if os(iOS)
        if #available(iOS 26, *) {
            TabView(selection: $tab) {
                ForEach(SectionTab.allCases) { item in
                    screen(item)
                        .tabItem { Label(item.rawValue, systemImage: item.symbol) }
                        .tag(item)
                }
            }
        } else {
            legacyNavigation
        }
        #else
        legacyNavigation
        #endif
    }

    private var legacyNavigation: some View {
        VStack(spacing: 0) {
            screen(tab)
            HStack(spacing: 0) {
                ForEach(SectionTab.allCases) { item in
                    Button {
                        tab = item
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: item.symbol).font(.system(size: 20, weight: .semibold)).frame(height: 23)
                            Text(item.rawValue).font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(tab == item ? Color.ember : Color.mist)
                        .frame(maxWidth: .infinity).padding(.vertical, 11).contentShape(Rectangle())
                    }
                    .accessibilityAddTraits(tab == item ? .isSelected : [])
                }
            }
            .background(.regularMaterial)
            .overlay(alignment: .top) { Divider() }
        }
    }

    private func screen(_ item: SectionTab) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 9) {
                Image(systemName:"steeringwheel").font(.system(size:29,weight:.medium)).foregroundStyle(Color.ember).frame(width: 38, height: 38)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                Text("路映").font(.system(size: 25, weight: .black))
                Text("RoadMuse").font(.system(size: 17, weight: .heavy, design: .rounded).italic())
                    .foregroundStyle(Color.ember).padding(.leading, -3)
                Spacer()
                roundSymbol("questionmark", "使用指南") { panel = .help(item == .sound ? moment : nil) }
            }
            .padding(.horizontal, 20).padding(.vertical, 10)


            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch item {
                    case .browse:
                        CollectionView(group: $group) { panel = .edit($0) }
                    case .garage:
                        GarageView(edit: { panel = .edit($0) }, guide: { panel = .help(nil) }) {
                            group = .all
                            tab = .browse
                        }
                    case .sound:
                        SoundsView(moment: $moment) { panel = .help(moment) }
                    }
                }
                .frame(maxWidth: 560).padding(.horizontal, 20).padding(.top, 7).padding(.bottom, 28)
                .frame(maxWidth: .infinity)
            }
            .id(today.short)
            .scrollIndicators(.hidden)
        }
        .background {
            LinearGradient(colors: [Color(rgb: 0x151C2A), Color.night, Color.night],
                           startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
        }
    }
}

func roundSymbol(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
    Button(action: action) {
        Image(systemName: symbol).font(.system(size: 16, weight: .bold))
            .frame(width: 42, height: 42).contentShape(Circle())
            .roadGlass(in: Circle(), interactive: true)
    }
    .accessibilityLabel(label)
}

struct SolidButton: View {
    let title: String
    var symbol: String = "plus"
    var action: () -> Void
    var body: some View {
        if #available(iOS 26, macOS 26, *) {
            Button(action: action) {
                label.foregroundStyle(Color.night)
            }
            .buttonStyle(.glassProminent)
            .tint(Color.ember)
        } else {
            Button(action: action) {
                label.foregroundStyle(Color.night)
                    .background(Color.ember, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                    .contentShape(Rectangle())
            }
        }
    }

    private var label: some View {
        Label(title, systemImage: symbol)
            .font(.system(size: 16, weight: .bold))
            .frame(maxWidth: .infinity).frame(minHeight: 45)
    }
}

struct PageTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).font(.system(size: 24, weight: .bold)).accessibilityAddTraits(.isHeader) }
}

extension View {
    func panelSurface(_ padding: CGFloat = 16) -> some View {
        self.padding(padding).background(Color.surface, in: RoundedRectangle(cornerRadius: 21, style: .continuous))
    }
    func squareTile() -> some View {
        self.aspectRatio(1, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 23, style: .continuous))
    }
}

struct GuideLink: View {
    var title: String
    var symbol = "car.fill"
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol).foregroundStyle(Color.ember)
                Text(title).font(.system(size: 15, weight: .semibold))
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.mist)
            }.panelSurface().contentShape(Rectangle())
        }
    }
}
