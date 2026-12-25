import SwiftUI
import UniformTypeIdentifiers

struct SoundsView: View {
    @EnvironmentObject var studio: Studio
    @Binding var moment: Moment
    let guide: () -> Void
    @State private var importing = false
    @State private var removing: Clip?

    var body: some View {
        PageTitle("提示音")
        HStack(spacing: 5) {
            ForEach(Moment.allCases) { item in
                Button {
                    studio.stop()
                    moment = item
                } label: {
                    Text(item.name).font(.system(size: 15, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .foregroundStyle(item == moment ? Color.night : Color.mist)
                        .background(item == moment ? Color.ember : Color.clear, in: Capsule())
                        .contentShape(Rectangle())
                }
                .accessibilityAddTraits(moment == item ? .isSelected : [])
            }
        }
        .padding(4).background(Color.surface, in: Capsule())

        VStack(alignment: .leading, spacing: 12) {
            Text(moment.condition).font(.system(size: 18, weight: .bold))
            Text("点名称选用，点播放键试听。首次使用需在「快捷指令」中设置自动化。")
                .font(.system(size: 14)).foregroundStyle(Color.mist).fixedSize(horizontal: false, vertical: true)
            ForEach(studio.sounds.clips) { clip in
                let chosen = studio.sounds.tone(moment).id == clip.id
                HStack(spacing: 12) {
                    Button { studio.toggle(clip) } label: {
                        Image(systemName: studio.playing == clip.id ? "stop.fill" : "play.fill")
                            .font(.system(size: 15, weight: .semibold)).foregroundStyle(chosen ? Color.night : Color.white)
                            .frame(width: 44, height: 44)
                            .background(chosen ? Color.ember : Color.white.opacity(0.09), in: Circle())
                    }.accessibilityLabel((studio.playing == clip.id ? "停止" : "试听") + clip.title)
                    Button { studio.assign(clip, to: moment) } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(clip.title).lineLimit(1).font(.system(size: 16, weight: .semibold))
                                Text((clip.imported ? "已导入" : "内置") + "  ·  " + String(format: "%.1f 秒", clip.duration))
                                    .font(.system(size: 13)).foregroundStyle(Color.mist)
                            }
                            Spacer(minLength: 2)
                            Image(systemName: chosen ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 20)).foregroundStyle(chosen ? Color.ember : Color.mist)
                        }
                        .frame(minHeight: 48).contentShape(Rectangle())
                    }.accessibilityAddTraits(chosen ? .isSelected : [])
                    if clip.imported {
                        Button { removing = clip } label: {
                            Image(systemName: "trash").foregroundStyle(Color.mist).frame(width: 30, height: 44)
                        }.accessibilityLabel("删除" + clip.title)
                    }
                }.panelSurface(14)
            }
        }.confirmationDialog("删除这段音频？使用它的场景会恢复默认音效。",
                             isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
                             titleVisibility: .visible, presenting: removing) { clip in
            Button("删除", role: .destructive) { studio.deleteSound(clip) }
            Button("取消", role: .cancel) {}
        }
        VStack(spacing: 10) {
            SolidButton(title: "导入并选用音频", symbol: "square.and.arrow.down") {
                studio.stop()
                importing = true
            }
            Text("支持 WAV、MP3、M4A、AIFF，最长 15 秒，最大 5 MB。")
                .font(.system(size: 12)).foregroundStyle(Color.mist)
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.wav, .mp3, .mpeg4Audio, .aiff]) { result in
            do { try studio.addSound(result.get(), to: moment) }
            catch { studio.problem = error.localizedDescription }
        }
        GuideLink(title: "设置快捷指令自动化", symbol: "bolt.fill", action: guide)
    }
}

struct GuideView: View {
    let moment: Moment?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                PageTitle(moment == nil ? "添加小组件" : "设置自动化")
                Spacer()
                roundSymbol("xmark", "关闭") { dismiss() }
            }.padding(.horizontal, 20).padding(.top, 15)
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if let moment {
                        step(1, "选择触发条件", "在 iPhone「快捷指令」的自动化中新增个人自动化。"
                             + (moment == .arrive ? "选择「到达」并指定家庭地址。" : "选择 CarPlay，勾选「\(moment.name)」对应的条件。")
                             + "如系统提供「立即运行」，可按需选用。")
                        step(2, "获取音频文件", "新建空白自动化，搜索并添加「获取路映提示音」，将场景设为「\(moment.name)」。")
                        step(3, "播放声音", "添加系统的「播放声音」操作，输入选上一步返回的文件。保存后，先在停车时运行测试。")
                        note("每个场景需单独设置。锁屏权限、静音状态及音频路由会影响播放，断开时声音可能从手机发出。到家位置由系统快捷指令管理。")
                        #if os(iOS)
                        if let url = URL(string: "shortcuts://") {
                            Link("打开快捷指令", destination: url).foregroundStyle(Color.ember).font(.headline)
                        }
                        #endif
                    } else {
                        step(1, "先保存作品", "在「小组件」里选择模板并保存。在「我的作品」里轻点「使用」，可切换默认显示内容。")
                        step(2, "添加到 iPhone 主屏幕", "长按主屏幕空白处，进入编辑并添加小组件，搜索「路映」，选择「路映随行卡」。如需固定作品，长按组件并选择「编辑小组件」。")
                        step(3, "添加到 CarPlay", "配对车辆后，在 iPhone 的「设置」→「通用」→「CarPlay 车载」中选择车辆，进入「小组件」，把路映加入组件叠放。连接后滑动到车载组件页。")
                        note("普通 CarPlay 的小组件需要 iOS 26 或更新版本。组件留空时跟随当前作品。车辆可能省略背景，刷新时间由系统安排。照片和文字可能对同车乘客可见，请在停车时设置。")
                    }
                }.padding(20)
            }
            SolidButton(title: "知道了", symbol: "checkmark") { dismiss() }.padding(20)
        }
    }

    func step(_ number: Int, _ title: String, _ body: String) -> some View {
        HStack(alignment: .top, spacing: 13) {
            Text("\(number)").font(.system(size: 15, weight: .heavy, design: .rounded))
                .frame(width: 28, height: 28).background(Color.ember, in: Circle()).foregroundStyle(Color.night)
            VStack(alignment: .leading, spacing: 7) {
                Text(title).font(.system(size: 17, weight: .bold))
                Text(body).font(.system(size: 15)).lineSpacing(4).foregroundStyle(Color.mist)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    func note(_ text: String) -> some View {
        Text(text).font(.system(size: 14)).lineSpacing(4).foregroundStyle(Color.mist)
            .fixedSize(horizontal: false, vertical: true).panelSurface()
    }
}
