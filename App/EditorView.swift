import SwiftUI
import PhotosUI

enum PreviewMode: String, CaseIterable, Identifiable {
    case color = "彩色"
    case glass = "玻璃"
    case tinted = "着色"
    case carPlay = "CarPlay"

    var id: Self { self }

    var appearance: CardAppearance {
        switch self {
        case .color: return .color
        case .glass: return .glassPreview
        case .tinted: return .tintPreview
        case .carPlay: return .carPlay
        }
    }

    var caption: String {
        switch self {
        case .color: return "主屏幕 · 保留插画原色"
        case .glass: return "主屏幕 · 模拟系统透明外观"
        case .tinted: return "主屏幕 · 模拟系统统一着色"
        case .carPlay: return "车载组件页 · 模拟背景移除"
        }
    }
}

struct EditorView: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.dismiss) private var dismiss
    @State var draft: Design
    let saved: () -> Void
    @State private var previewMode = PreviewMode.color
    @State private var newPhoto: Data?
    @State private var decoded: CGImage?
    @State private var pickerItem: PhotosPickerItem?
    @State private var importing = false
    @State private var processing = false
    @State private var issue: String?
    @State private var changed = false
    @State private var confirm = false

    private var swatches: [Ink] {
        Ink.allCases.filter { !draft.style.isScenic || $0 != .ink }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                roundSymbol("xmark", "取消") {
                    if changed { confirm = true } else { dismiss() }
                }
                Spacer()
                Text(draft.style.label).font(.system(size: 18, weight: .bold))
                Spacer()
                roundSymbol("questionmark", "预览说明") {
                    issue = "玻璃和着色预览模拟 iPhone 主屏幕外观。实际颜色、透明度和圆角由系统和壁纸决定。车载预览模拟 CarPlay 移除背景，请停车后再编辑。"
                }
            }.padding(.horizontal, 15).padding(.top, 15).padding(.bottom, 5)
            ScrollView {
                VStack(spacing: 17) {
                    Picker("预览方式", selection: $previewMode) {
                        ForEach(PreviewMode.allCases) { mode in Text(mode.rawValue).tag(mode) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .accessibilityIdentifier("appearance-picker")
                    .frame(maxWidth: 390)

                    preview
                    options
                    if draft.showText { styleOptions }
                }.padding(.horizontal, 20).padding(.bottom, 20)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollIndicators(.hidden)

            SolidButton(title: "保存并使用", symbol: "checkmark") {
                do {
                    try studio.save(draft, newPhoto: newPhoto)
                    saved()
                } catch { issue = error.localizedDescription }
            }
            .disabled(processing).opacity(processing ? 0.45 : 1)
            .padding(.horizontal, 20).padding(.top, 9).padding(.bottom, 15)
        }
        .onChange(of: draft) { _, _ in changed = true }
        .interactiveDismissDisabled(changed)
        .confirmationDialog("放弃本次修改？", isPresented: $confirm, titleVisibility: .visible) {
            Button("放弃修改", role: .destructive) { dismiss() }
            Button("继续编辑", role: .cancel) {}
        }
        .alert("路映", isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } })) {
            Button("知道了") { issue = nil }
        } message: { Text(issue ?? "") }
        .task(id: pickerItem) {
            guard let item = pickerItem else { return }
            processing = true
            defer { processing = false }
            do {
                guard let raw = try await item.loadTransferable(type: Data.self) else { throw RoadError.unreadablePhoto }
                let data = try await Task.detached(priority: .userInitiated) { try Art.prepare(raw) }.value
                try Task.checkCancellation()
                usePhoto(data)
            } catch { if !Task.isCancelled { issue = error.localizedDescription } }
        }
    }

    private var preview: some View {
        VStack(spacing: 8) {
            let isCar = previewMode == .carPlay
            let isGlass = previewMode == .glass || previewMode == .tinted
            ZStack {
                if isGlass {
                    RoundedRectangle(cornerRadius: 28)
                        .fill(LinearGradient(colors: [Color(rgb: 0x193A54), Color(rgb: 0x383259), Color(rgb: 0x17233C)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                    Ellipse()
                        .fill(Color(rgb: 0x72B2BE).opacity(0.23))
                        .rotationEffect(.degrees(-19))
                        .frame(width: 228, height: 63).blur(radius: 24).offset(x: 49, y: 38)
                }
                if isCar {
                    RoundedRectangle(cornerRadius: 28)
                        .fill(LinearGradient(colors: [Color(rgb: 0x1E3243), Color(rgb: 0x090E18)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(.white.opacity(0.15)))
                    HStack {
                        VStack(spacing: 12) {
                            Image(systemName: "cellularbars").font(.caption)
                            Spacer()
                            Image(systemName: "location.fill").foregroundStyle(Ink.sky.color)
                            Image(systemName: "phone.fill").foregroundStyle(Ink.mint.color)
                            Image(systemName: "square.grid.2x2.fill")
                        }.font(.system(size: 17)).padding(.vertical, 19).frame(width: 49)
                        Divider()
                        Spacer()
                    }.accessibilityHidden(true)
                }
                CardFace(design: draft, photo: decoded ?? studio.photo(draft.photo), appearance: previewMode.appearance)
                    .frame(width: isCar ? 155 : 182, height: isCar ? 155 : 182)
                    .background {
                        if isGlass {
                            GlassPreviewBackdrop(tinted: previewMode == .tinted)
                        } else if isCar {
                            RoundedRectangle(cornerRadius: 22).fill(.white.opacity(0.07))
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: isCar || isGlass ? 22 : 31))
                    .padding(.leading, isCar ? 50 : 0)
                if processing { ProgressView().panelSurface() }
            }
            .frame(height: 207)
            .clipShape(RoundedRectangle(cornerRadius: 28))
            Text(previewMode.caption)
                .font(.caption).foregroundStyle(Color.mist)
                .accessibilityIdentifier("appearance-description")
        }
    }

    private var illustratedPurpose: Binding<CardPurpose> {
        Binding(get: { draft.purpose }, set: { draft.illustratedLayout = $0 })
    }

    private func usePhoto(_ data: Data) {
        newPhoto = data
        decoded = Art.decode(data)
        changed = true
    }

    private var options: some View {
        VStack(alignment: .leading, spacing: 14) {
            if draft.style == .photo {
                HStack {
                    #if os(iOS)
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Label("选择照片", systemImage: "photo.on.rectangle").foregroundStyle(Color.ember)
                    }
                    .disabled(processing)
                    #else
                    Button { importing = true } label: {
                        Label("选择照片", systemImage: "photo.on.rectangle").foregroundStyle(Color.ember)
                    }
                    .fileImporter(isPresented: $importing, allowedContentTypes: [.image]) { result in
                        do {
                            let url = try result.get()
                            let scoped = url.startAccessingSecurityScopedResource()
                            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                            usePhoto(try Art.prepare(Data(contentsOf: url)))
                        } catch { issue = error.localizedDescription }
                    }
                    #endif
                    Spacer()
                    if draft.photo != nil || newPhoto != nil {
                        Button("恢复示例") {
                            newPhoto = nil
                            decoded = nil
                            draft.photo = nil
                            pickerItem = nil
                        }.foregroundStyle(Color.mist).disabled(processing)
                    }
                }
                Text("居中裁成方形，仅将处理后的照片保存在本机。").font(.system(size: 13)).foregroundStyle(Color.mist)
                Divider()
            }
            if draft.style.illustration != nil {
                Picker("布局", selection: illustratedPurpose) {
                    ForEach(CardPurpose.illustratedLayouts) { layout in Text(layout.title).tag(layout) }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("illustrated-layout")
                Divider()
            }
            if draft.style.isScenic {
                Toggle("显示文字和图标", isOn: $draft.showText).toggleStyle(.switch)
            }
            if draft.showText {
                if draft.style.isScenic { Divider() }
                field((draft.style == .plate || draft.style == .tag) ? "车牌文字" : "标题", $draft.title, limit: draft.titleLimit,
                      lines: draft.style == .message ? 3 : 1)
                if draft.style.illustration != nil || !draft.purpose.usesDate {
                    Divider()
                    field("副标题", $draft.detail, limit: 18)
                }
                if draft.purpose == .countdown {
                    Divider()
                    DatePicker("目标日期", selection: Binding(get: { draft.day.date() },
                                                          set: { draft.day = Day($0) }), displayedComponents: .date)
                }
            }
        }
        .font(.system(size: 15, weight: .medium)).panelSurface()
    }

    private func field(_ label: String, _ value: Binding<String>, limit: Int, lines: Int = 1) -> some View {
        HStack(spacing: 10) {
            Text(label).foregroundStyle(Color.mist).frame(minWidth: 52, alignment: .leading)
            TextField(label, text: value, axis: .vertical)
                .textFieldStyle(.plain).lineLimit(1...lines)
                .onChange(of: value.wrappedValue) { _, new in
                    let clipped = String(new.prefix(limit))
                    let cleaned = lines == 1 ? clipped.replacingOccurrences(of: "\n", with: " ") :
                        clipped.components(separatedBy: .newlines).prefix(lines).joined(separator: "\n")
                    if cleaned != new { value.wrappedValue = cleaned }
                }
            Text("\(value.wrappedValue.count)/\(limit)").font(.system(size: 11).monospacedDigit())
                .foregroundStyle(Color.mist)
        }.frame(minHeight: 30)
    }

    private var styleOptions: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text(draft.style.isScenic || draft.style.illustration != nil ? "点缀色" : "配色").font(.system(size: 15, weight: .semibold))
            LazyVGrid(columns: [.init(.adaptive(minimum: 39), spacing: 4)], spacing: 4) {
                ForEach(swatches) { ink in
                    Button { draft.ink = ink } label: {
                        Circle().fill(ink.color)
                            .overlay {
                                if draft.ink == ink {
                                    Image(systemName: "checkmark").font(.system(size: 13, weight: .black))
                                        .foregroundStyle(ink.foreground)
                                }
                            }
                            .frame(width: 32, height: 32)
                            .frame(maxWidth: .infinity, minHeight: 40).contentShape(Rectangle())
                    }.accessibilityLabel(ink.name).accessibilityAddTraits(draft.ink == ink ? .isSelected : [])
                }
            }
            Divider()
            Text("图标").font(.system(size: 15, weight: .semibold))
            HStack(spacing: 4) {
                ForEach(Motif.allCases) { motif in
                    Button { draft.motif = motif } label: {
                        Image(systemName: motif.rawValue).font(.system(size: 17))
                            .foregroundStyle(motif == draft.motif ? Color.night : Color.mist)
                            .frame(width: 34, height: 34)
                            .background(motif == draft.motif ? Color.ember : Color.clear, in: Circle())
                            .frame(maxWidth: .infinity, minHeight: 40).contentShape(Rectangle())
                    }.accessibilityLabel(motif.name).accessibilityAddTraits(draft.motif == motif ? .isSelected : [])
                }
            }
        }.panelSurface()
    }
}
