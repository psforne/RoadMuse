# 路映 RoadMuse 0.1

路映是一款中文 iPhone 小组件编辑器。用照片、日期、倒计时和汽车主题海报制作随行卡，保存在本机。主应用面向 iOS 17 及以上版本。普通 CarPlay 从 iOS 26 起支持这类小组件，车载端采用系统提供的组件页。[Apple CarPlay 开发指南](https://developer.apple.com/download/files/CarPlay-Developer-Guide.pdf)

<p align="center">
  <img src="Preview/iPhone.png" width="270" alt="超跑时钟、仪表日历和数字铭牌">
  <img src="Preview/Editor.png" width="270" alt="路映组件编辑器">
</p>

## 在 Mac 上试用

在项目目录运行 `./Tools/preview.sh`，然后打开 `Preview/RoadMuse.app`。它使用相同的 SwiftUI 页面和数据模型，照片通过文件选择器导入。Mac 预览版将数据保存在 `~/Library/Application Support/RoadMusePreview/Library-v1`，与手机相互独立。

1. 点「超跑时钟」，修改标题、图标和点缀色。切换「主屏幕」和「CarPlay」查看两种预览。
2. 点「保存并使用」，在「我的作品」里查看成品。用右上角加号再做一张，点「使用」切换当前作品。省略号菜单可制作副本或删除作品。
3. 在「提示音」中选场景，点播放键试听，点名称选用。切换页面后选择仍会保留。
4. 点右上角问号查看小组件或声音设置步骤。

[首页](Preview/Home.png) · [编辑器](Preview/Editor.png) · [作品库](Preview/Library.png) · [提示音](Preview/Sounds.png) · [全部卡片及背景移除效果](Preview/Cards.png)

预览图由 Mac 上的 SwiftUI 页面渲染。实际车机决定组件边距、背景和缩放。[Apple 的组件适配说明](https://developer.apple.com/documentation/widgetkit/adding-standby-and-carplay-support-to-your-widget)

## 在 iPhone 上运行

- **模拟器** 安装完整版 [Xcode](https://apps.apple.com/app/xcode/id497799835) 并完成首次启动，确认有 iOS 17 及以上的模拟器运行环境和 iPhone 设备。双击 [Simulator.command](Tools/Simulator.command)，或打开 [RoadMuse.xcodeproj](RoadMuse.xcodeproj) 选择 RoadMuse 和 iPhone 模拟器后运行。脚本优先使用已启动的兼容 iPhone，不改全局开发工具路径。
- **真机** 将 [Local.xcconfig.example](Config/Local.xcconfig.example) 复制为 `Config/Local.xcconfig`。替换 `ROAD_BUNDLE_ID` 和 `DEVELOPMENT_TEAM`，使用自己的唯一标识和有 App Groups 能力的开发团队。也可以在 Xcode 中为两个 target 选择同一团队。检查两边的 App Groups 均启用了 `group.<你的 ROAD_BUNDLE_ID>`，并且描述文件包含这个组。连接 iPhone，选择设备并运行 RoadMuse。
- **标识关系** 主应用使用 `$(ROAD_BUNDLE_ID)`，扩展使用 `$(ROAD_BUNDLE_ID).widget`。两者从同一份配置读取 `$(ROAD_GROUP)`。若出现「共享空间不可用」，先检查签名、描述文件和各 target 的 App Groups。[Apple 的 App Groups 设置说明](https://developer.apple.com/documentation/xcode/configuring-app-groups)

工程没有第三方运行时依赖。Xcode 工程已生成，正常使用无需安装 Ruby gem。仅在需要重新生成工程时使用 `Tools/project.rb` 和 xcodeproj 1.27.0，重新生成会覆盖工程内的手工设置。

## 添加随行卡

- 保存一张作品后，在 iPhone 主屏幕长按空白处，添加「路映随行卡」。默认跟随当前作品。如果需独立显示多张，长按其中一张选择编辑小组件，设置「固定作品」。
- 在已配对的 iPhone 上进入「设置 → 通用 → CarPlay 车载 → 车辆 → 小组件」，将路映加入叠放。连接后滑动到组件页。请停车后设置，避免选择不希望同车乘客看到的照片或信息。[Apple 的 CarPlay 组件介绍](https://developer.apple.com/videos/play/wwdc2025/216/)
- 删除固定作品后，组件回到当前作品。没有作品时显示默认海报。日期和倒计时预排七个本地午夜，实际刷新时机由系统决定。

## 设置连接、断开或到家提示音

在 iPhone「快捷指令」内分别创建需要的个人自动化。条件选 CarPlay 连接、CarPlay 断开或到达指定地点，再依次加入「获取路映提示音」和系统「播放声音」。给第一步选择对应场景，将返回的音频文件传给第二步。按需选择立即运行。之后换声音只需更改路映里的选择。[Apple 的自动化说明](https://support.apple.com/guide/shortcuts/add-automations-apdfbdbd7123/ios) · [App Intent 的返回值](https://developer.apple.com/documentation/appintents/returning-results-and-dialogues-from-an-app-intent)

三段内置音效可直接试听。支持导入 WAV、M4A、MP3、AIFF，最多 15 秒及 5 MB。删除自定义音频后，使用它的场景会恢复内置音效。实际播放取决于系统授权、锁屏状态和音频路由。断开车机时可能由手机发声。路映不在后台持续监听车辆或位置。

## 工程与验证

| 路径 | 内容 |
| --- | --- |
| `App/` | 模板浏览、编辑器、作品库、音频试听与导入、快捷指令 |
| `Shared/` | 数据模型、App Group 文件、照片压缩、共用卡片视图 |
| `Widget/` | WidgetKit 小型组件、固定作品选择、时间线 |
| `Config/` | 签名变量、主应用与扩展的 Info.plist 和权限 |
| [Resources/ARTWORK.md](Resources/ARTWORK.md) | 插画、图标、提示词和声音来源 |
| `Tests/Smoke.swift` | 在临时目录运行的自动检查，不触碰用户作品 |

- `./Tools/test.sh` 检查 Swift 类型、数据读写、图片和音频、App Intent 返回文件、组件时间线、签名配置和工程引用。存在 iOS 模拟器 SDK 时还会执行一次不签名的模拟器构建。
- `./Tools/render.sh` 从独立的演示数据重新导出界面图。
- `./Tools/preview.sh` 编译并对当前架构的 Mac 预览版做本地临时签名。

本次在 Apple 芯片 Mac 上完成 67 项检查、工程结构检查、macOS 和 Mac Catalyst 类型检查，以及 Mac 预览版的构建、启动和界面渲染。已在 Xcode 27.3 完成 iPhone 未签名构建和 iOS 27.3 模拟器构建。[模拟器截图](Preview/iPhone.png)。运行 ./Tools/Verify-iPhone.command 可复测保存、重新启动和场景切换。已签名安装到 iPhone 15 Pro，最新界面在模拟器中通过了自动化测试。交付范围为本地免费首版，暂未接入订阅、联网商城和动态 GIF。

### 待在完整 Xcode 和设备上验证

- [ ] 构建并运行 iPhone 版本，确认系统识别小组件、App Group 和「获取路映提示音」。
- [ ] 在手机中选取照片，添加两张组件，确认一张跟随当前作品、一张固定到指定作品。重启后再次检查。
- [ ] 在 iOS 26 或更新版本连接兼容车辆，停车检查车载尺寸、对比度、锁屏状态与午夜刷新。
- [ ] 分别在有线、无线连接下验证三个自动化场景的授权、音量、输出设备以及导入声音切换。
