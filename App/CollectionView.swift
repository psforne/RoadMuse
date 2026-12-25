import SwiftUI

enum CollectionGroup: String, CaseIterable, Identifiable {
    case all = "全部", travel = "车旅", dates = "日期", saved = "收藏"
    var id: String { rawValue }
}

struct CollectionView: View {
    @EnvironmentObject var studio: Studio
    @Binding var group: CollectionGroup
    let edit: (Design) -> Void

    var visible: [CardStyle] {
        let items: [CardStyle] = [.gt, .dial, .tag, .message, .photo, .countdown, .calendar, .plate, .coast, .summit]
        switch group {
        case .all: return items.filter { $0 != .gt }
        case .travel: return items.filter { !$0.usesDate }
        case .dates: return items.filter(\.usesDate)
        case .saved: return items.filter { studio.garage.favorites.contains($0) }
        }
    }
    var body: some View {
        if group == .all {
            Button { edit(.sample(.gt)) } label: {
                Color.surface.aspectRatio(1.48, contentMode: .fit)
                    .overlay { Artwork(name: "gt", pixels: 1100) }
                    .overlay {
                        LinearGradient(stops: [.init(color: .clear, location: 0.54),
                                               .init(color: .black.opacity(0.85), location: 1)],
                                       startPoint: .top, endPoint: .bottom)
                    }
                    .overlay(alignment: .topLeading) {
                        TimelineView(.everyMinute) { context in
                            HStack(alignment:.firstTextBaseline,spacing:10) {
                                Text(context.date,format:.dateTime.hour(.twoDigits(amPM:.omitted)).minute())
                                    .font(.system(size:30,weight:.bold,design:.rounded)).monospacedDigit()
                                Text(context.date,format:.dateTime.month(.twoDigits).day(.twoDigits)).font(.system(size:14,weight:.semibold,design:.monospaced)).foregroundStyle(Color.mist)
                            }
                        }
                            .padding(.horizontal, 11).padding(.vertical, 6)
                            .background(.black.opacity(0.62), in: Capsule()).padding(16)
                    }
                    .overlay(alignment: .bottom) {
                        HStack(alignment: .center) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("GT   /   01     SPORT").font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .tracking(1.5).foregroundStyle(Color.ember)
                                Text("超跑时钟").font(.system(size: 26, weight: .bold))
                            }
                            Spacer()
                            Image(systemName: "arrow.up.right").font(.system(size: 17, weight: .bold))
                                .foregroundStyle(Color.night)
                                .frame(width: 44, height: 44).background(Color.ember, in: Circle())
                        }.padding(18)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 27, style: .continuous))
            }
            .accessibilityLabel("编辑精选主题，超跑时钟")
            .overlay(alignment: .topTrailing) { favorite(.gt, overArt: true).padding(9) }
        }

        VStack(alignment: .leading, spacing: 15) {
            HStack {
                PageTitle("小组件")
                Spacer()
                Text("\(visible.count + (group == .all ? 1 : 0)) 款")
                    .font(.system(size: 14, weight: .medium)).foregroundStyle(Color.mist)
            }
            HStack(spacing: 8) {
                ForEach(CollectionGroup.allCases) { category in
                    Button { group = category } label: {
                        HStack(spacing: 5) {
                            if category == .saved { Image(systemName: "heart.fill").font(.system(size: 11)) }
                            Text(category.rawValue)
                        }
                        .font(.system(size: 14, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .foregroundStyle(category == group ? Color.night : Color.mist)
                        .background(category == group ? Color.ember : Color.surface, in: Capsule())
                        .contentShape(Rectangle())
                    }
                    .accessibilityAddTraits(group == category ? .isSelected : [])
                }
            }
            if visible.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "heart").font(.largeTitle).foregroundStyle(Color.ember)
                    Text("轻点模板旁的爱心，收藏喜欢的设计。")
                        .font(.system(size: 15)).foregroundStyle(Color.mist)
                }.frame(maxWidth: .infinity).padding(.vertical, 55)
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible())], spacing: 12) {
                ForEach(visible) { style in
                    VStack(spacing: 2) {
                        Button { edit(.sample(style)) } label: {
                            CardFace(design: .sample(style)).squareTile().overlay(RoundedRectangle(cornerRadius:23,style:.continuous).stroke(.white.opacity(0.13))).contentShape(Rectangle())
                        }.accessibilityLabel("制作\(style.label)")
                        HStack(spacing: 0) {
                            Button { edit(.sample(style)) } label: {
                                Text(style.label).font(.system(size: 15, weight: .medium))
                                    .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                                    .padding(.leading, 4)
                            }
                            favorite(style)
                        }
                    }
                }
            }
        }
    }

    func favorite(_ style: CardStyle, overArt: Bool = false) -> some View {
        let selected = studio.garage.favorites.contains(style)
        return Button { studio.favorite(style) } label: {
            Image(systemName: selected ? "heart.fill" : "heart")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(selected ? Color.ember : (overArt ? Color.white : Color.mist))
                .frame(width: 34, height: 34)
                .background(.black.opacity(overArt ? 0.55 : 0), in: Circle())
                .frame(width: 42, height: 42).contentShape(Rectangle())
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
