import AppIntents
import Foundation
import UniformTypeIdentifiers

extension Moment: AppEnum {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "用车场景"
    static var caseDisplayRepresentations: [Moment: DisplayRepresentation] = [
        .connect: "连接", .disconnect: "断开", .arrive: "到家"
    ]
}

/// Return a file to Shortcuts' Play Sound action. No persistent background audio session.
struct FetchRoadSound: AppIntent {
    static var title: LocalizedStringResource = "获取路映提示音"
    static var description = IntentDescription("获取所选场景的音频文件。请在下一步添加「播放声音」。")
    static var openAppWhenRun = false
    @Parameter(title: "场景", default: .connect) var moment: Moment

    static var parameterSummary: some ParameterSummary {
        Summary("获取\(\.$moment)提示音")
    }

    func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> {
        .result(value: try Self.file(for: moment, disk: Disk.shared()))
    }

    static func file(for moment: Moment, disk: Disk) throws -> IntentFile {
        let url = try disk.clipURL(disk.loadSounds().tone(moment))
        let data = try Data(contentsOf: url)
        return IntentFile(data: data, filename: url.lastPathComponent,
                                        type: UTType(filenameExtension: url.pathExtension) ?? .audio)
    }
}
