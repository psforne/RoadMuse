import SwiftUI

enum CollectionGroup: String, CaseIterable, Identifiable {
    case all, tech, sweet, retro, saved

    var id: Self { self }

    var theme: Theme? { Theme(rawValue: rawValue) }

    var title: String {
        if let theme { return theme.title }
        return self == .saved ? "收藏" : "全部"
    }
}

struct CollectionView: View {
    @EnvironmentObject var studio: Studio
    @Binding var group: CollectionGroup
    @State private var purpose: CardPurpose?
    @State private var showGlass = false
    let edit: (Design) -> Void

    private let items: [CardStyle] = [
        .pulse, .berry, .desert, .orbit, .cloud, .diner,
        .gt, .dial, .tag, .photo, .plate, .countdown, .calendar, .message, .coast, .summit
    ]

    private var visible: [CardStyle] {
        items.filter { style in
            if group == .saved && !studio.garage.favorites.contains(style) { return false }
            if let theme = group.theme, style.theme != theme { return false }
            if let purpose, style.purpose != purpose { return false }
            return true
        }
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center) {
                heading
                Spacer(minLength: 12)
                glassToggle
            }
            VStack(alignment: .leading, spacing: 12) {
                heading
                glassToggle
            }
        }

        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(CollectionGroup.allCases) { category in
                    Button { group = category } label: {
                        Text(category.title)
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14).frame(minHeight: 36)
                            .foregroundStyle(group == category ? Color.night : .white.opacity(0.84))
                            .background(group == category ? category.theme?.color ?? Color.ember : .white.opacity(0.08), in: Capsule())
                    }
                    .accessibilityAddTraits(group == category ? .isSelected : [])
                    .accessibilityIdentifier("theme-\(category.rawValue)")
                }
            }
        }.scrollIndicators(.hidden).accessibilityLabel("组件风格")

        if group == .all && purpose == nil {
            feature
        }

        HStack {
            Text(group.theme.map { "\($0.title)系列" } ?? (group == .saved ? "我的收藏" : "全部模板"))
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
            Text("\(visible.count) 款").font(.footnote.weight(.medium)).foregroundStyle(Color.mist)
            Spacer(minLength: 8)
            purposeMenu
        }

        if visible.isEmpty {
            VStack(spacing: 11) {
                Image(systemName: group == .saved ? "heart" : "square.grid.2x2").font(.title)
                    .foregroundStyle(Color.ember)
                Text(group == .saved && purpose == nil ? "还没有收藏的模板" : "没有符合筛选条件的模板")
                    .font(.subheadline.weight(.medium))
                if purpose != nil {
                    Button("清除用途筛选") { purpose = nil }.foregroundStyle(Color.ember).padding(6)
                }
            }.frame(maxWidth: .infinity).padding(.vertical, 36)
        }

        LazyVGrid(columns: [.init(.adaptive(minimum: 135, maximum: 248), spacing: 14, alignment: .top)], spacing: 16) {
            ForEach(visible) { style in
                tile(style)
            }
        }
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("组件库").font(.largeTitle.weight(.heavy)).accessibilityAddTraits(.isHeader)
            Text("用插画和信息搭配你的车载卡片")
                .font(.subheadline).foregroundStyle(Color.mist)
        }
    }

    private var glassToggle: some View {
        Button { showGlass.toggle() } label: {
            Label(showGlass ? "玻璃" : "彩色", systemImage: showGlass ? "circle.lefthalf.filled" : "circle.lefthalf.striped.horizontal")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(showGlass ? Color.ember : .white)
                .padding(.horizontal, 13).frame(minHeight: 40)
                .roadGlass(in: Capsule(), interactive: true)
        }
        .accessibilityLabel("模板玻璃预览")
        .accessibilityValue(showGlass ? "玻璃" : "彩色")
        .accessibilityAddTraits(showGlass ? .isSelected : [])
    }

    private var purposeMenu: some View {
        Menu {
            Picker("用途", selection: $purpose) {
                Text("全部用途").tag(nil as CardPurpose?)
                ForEach(CardPurpose.allCases) { item in Text(item.title).tag(Optional(item)) }
            }
        } label: {
            Label(purpose?.title ?? "全部用途", systemImage: "line.3.horizontal.decrease")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(purpose == nil ? Color.white : Color.ember)
                .padding(.horizontal, 12).frame(minHeight: 38)
                .roadGlass(in: Capsule(), interactive: true)
        }
        .accessibilityIdentifier("purpose-filter")
    }

    private var feature: some View {
        Button { edit(.sample(.pulse)) } label: {
            GeometryReader { geometry in
                let w = geometry.size.width
                let h = geometry.size.height
                ZStack(alignment: .bottomLeading) {
                    LinearGradient(colors: [Color(rgb: 0x111D2B), Color(rgb: 0x172C3E), Color(rgb: 0x1E2A49)],
                                   startPoint: .bottomLeading, endPoint: .topTrailing)
                    Circle().strokeBorder(.white.opacity(0.16), lineWidth: 1)
                        .frame(width: w * 0.62, height: w * 0.62).position(x: w * 0.71, y: h * 0.45)
                    Circle().strokeBorder(.white.opacity(0.09), lineWidth: 1)
                        .frame(width: w * 0.77, height: w * 0.77).position(x: w * 0.71, y: h * 0.45)
                    Artwork(name: "pulse", pixels: 900, fit: true,
                            appearance: showGlass ? .glassPreview : .color)
                        .frame(width: w * 0.91, height: h * 0.78)
                        .position(x: w * 0.54, y: h * 0.41)
                    LinearGradient(colors: [.black.opacity(0.72), .clear],
                                   startPoint: .bottom, endPoint: UnitPoint(x: 0.5, y: 0.44))
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("科技系列 · 时钟", systemImage: "bolt.fill")
                                .font(.caption.weight(.semibold)).foregroundStyle(Theme.tech.color)
                            Text("电光巡航").font(.title.bold()).foregroundStyle(.white)
                        }
                        Spacer()
                        Image(systemName: "arrow.up.right").font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white).frame(width: 44, height: 44)
                            .roadGlass(in: Circle(), interactive: true)
                    }.padding(16)
                }
            }
            .frame(height: 210)
            .clipShape(RoundedRectangle(cornerRadius: 27, style: .continuous))
        }
        .accessibilityLabel("编辑精选主题，电光巡航")
        .accessibilityIdentifier("featured-template")
    }

    private func tile(_ style: CardStyle) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Button { edit(.sample(style)) } label: {
                CardFace(design: .sample(style), appearance: showGlass ? .glassPreview : .color)
                    .aspectRatio(1, contentMode: .fit)
                    .background {
                        if showGlass {
                            GlassPreviewBackdrop(tinted: false)
                        }
                    }
                    .clipShape(.rect(cornerRadius: 22))
                    .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(.white.opacity(0.15)))
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("制作\(style.label)")
            .accessibilityIdentifier("template-\(style.rawValue)")

            HStack(spacing: 3) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(style.label).font(.subheadline.weight(.semibold)).lineLimit(1)
                    Text([style.theme?.title, style.purpose.title].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(style.theme?.color ?? Color.mist).lineLimit(1)
                }.padding(.leading, 3)
                Spacer(minLength: 0)
                favorite(style)
            }
        }
    }

    private func favorite(_ style: CardStyle) -> some View {
        let selected = studio.garage.favorites.contains(style)
        return Button { studio.favorite(style) } label: {
            Image(systemName: selected ? "heart.fill" : "heart")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(selected ? Color.ember : Color.mist)
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .accessibilityLabel((selected ? "取消收藏" : "收藏") + style.label)
    }
}

struct GarageView: View {
    @EnvironmentObject var studio: Studio
    @State private var removing: Design?
    let edit: (Design) -> Void
    let guide: () -> Void
    let create: () -> Void

    var body: some View {
        HStack {
            PageTitle("我的作品")
            Spacer()
            roundSymbol("plus", "新建作品", action: create)
        }
        if let current = studio.garage.active {
            VStack(spacing: 15) {
                Label("当前组件", systemImage: "checkmark.circle.fill")
                    .font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.ember)
                CardFace(design: current, photo: studio.photo(current.photo))
                    .squareTile().frame(width: 182, height: 182)
                Button { edit(current) } label: {
                    Label("编辑作品", systemImage: "slider.horizontal.3")
                        .font(.system(size: 15, weight: .medium))
                        .padding(.horizontal, 22).padding(.vertical, 11)
                        .background(.white.opacity(0.09), in: Capsule())
                }
            }.frame(maxWidth: .infinity).panelSurface(18)
            GuideLink(title: "如何添加到 CarPlay 和主屏幕？", action: guide)
            Text("全部作品 · \(studio.garage.designs.count)").font(.system(size: 18, weight: .semibold))
            LazyVStack(spacing: 12) {
                ForEach(studio.garage.designs) { item in
                    HStack(spacing: 12) {
                        Button { edit(item) } label: {
                            HStack(spacing: 12) {
                                CardFace(design: item, photo: studio.photo(item.photo))
                                    .frame(width: 64, height: 64)
                                    .clipShape(RoundedRectangle(cornerRadius: 13))
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(item.name.replacingOccurrences(of: "\n", with: " "))
                                        .font(.system(size: 16, weight: .semibold)).lineLimit(1)
                                    Text(item.style.label).font(.system(size: 13)).foregroundStyle(Color.mist)
                                }
                                Spacer(minLength: 0)
                            }.contentShape(Rectangle())
                        }
                        if current.id != item.id {
                            Button("使用") { studio.change { $0.select(item.id) } }
                                .font(.system(size: 14, weight: .bold)).foregroundStyle(Color.ember)
                                .frame(minWidth: 40, minHeight: 44)
                        } else {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.ember).accessibilityLabel("正在使用")
                        }
                        Menu {
                            Button("编辑") { edit(item) }
                            Button("制作副本") {
                                var copy = item
                                copy.id = UUID()
                                edit(copy)
                            }
                            Button("删除", role: .destructive) { removing = item }
                        } label: {
                            Image(systemName: "ellipsis").frame(width: 32, height: 44).contentShape(Rectangle())
                        }.menuIndicator(.hidden).menuStyle(.borderlessButton)
                    }.panelSurface(12)
                }
            }
            .confirmationDialog("删除这张作品？", isPresented: Binding(get: { removing != nil },
                                                             set: { if !$0 { removing = nil } }),
                                titleVisibility: .visible, presenting: removing) { item in
                Button("删除", role: .destructive) { studio.change { $0.remove(item.id) } }
                Button("取消", role: .cancel) {}
            } message: { _ in Text("使用这张作品的小组件会改为显示当前作品或默认海报。") }
        } else {
            VStack(spacing: 18) {
                CardFace(design: .sample(.summit)).squareTile().frame(width: 165, height: 165)
                Text("还没有作品").font(.title3.bold())
                Text("选一个模板，保存后就能添加到主屏幕或 CarPlay。")
                    .multilineTextAlignment(.center).foregroundStyle(Color.mist)
                SolidButton(title: "挑选模板", action: create)
            }.frame(maxWidth: .infinity).panelSurface(23)
            GuideLink(title: "查看添加步骤", action: guide)
        }
    }
}
