import Foundation

enum RoadError: LocalizedError {
    case missingGroup, unreadablePhoto, invalidSound, missingSound, noTitle
    var errorDescription: String? {
        switch self {
        case .missingGroup: return "共享空间不可用。请检查主应用和组件扩展的 App Group 签名。"
        case .unreadablePhoto: return "无法读取这张照片，请重新选择。"
        case .invalidSound: return "请选择 15 秒内、不超过 5 MB 的 WAV、M4A、MP3 或 AIFF 音频。"
        case .missingSound: return "找不到提示音，请重新选择。"
        case .noTitle: return "请填写卡片文字。"
        }
    }
}

/// One writer (the host app). The widget and Shortcuts only read atomically replaced files.
struct Disk {
    var root: URL
    static let kind = "RoadMuseCard"

    static func shared() throws -> Disk {
        #if os(iOS)
        guard let group = Bundle.main.object(forInfoDictionaryKey: "RoadMuseGroup") as? String,
              let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
        else { throw RoadError.missingGroup }
        #else
        let url = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                              appropriateFor: nil, create: true)
            .appendingPathComponent("RoadMusePreview", isDirectory: true)
        #endif
        return Disk(root: url.appendingPathComponent("Library-v1", isDirectory: true))
    }

    func read<T: Decodable>(_ file: String, fallback: T) throws -> T {
        let url = root.appendingPathComponent(file)
        do {
            return try JSONDecoder().decode(T.self, from: Data(contentsOf: url))
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return fallback
        }
    }

    func write(_ data: Data, to file: String) throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try data.write(to: root.appendingPathComponent(file), options: .atomic)
    }

    func loadGarage() throws -> Garage { try read("garage.json", fallback: Garage()) }
    func loadSounds() throws -> SoundBoard { try read("sounds.json", fallback: SoundBoard()) }

    func save(_ next: Garage, previous: Garage) throws {
        try write(JSONEncoder().encode(next), to: "garage.json")
        let unused = Set(previous.designs.compactMap(\.photo)).subtracting(next.designs.compactMap(\.photo))
        for id in unused { try? FileManager.default.removeItem(at: imageURL(id)) }
    }

    func save(_ board: SoundBoard) throws {
        try write(JSONEncoder().encode(board), to: "sounds.json")
    }

    func imageURL(_ id: UUID) -> URL { root.appendingPathComponent(id.uuidString + ".jpg") }
    func photo(_ id: UUID?) -> Data? {
        guard let id else { return nil }
        return try? Data(contentsOf: imageURL(id))
    }

    func clipURL(_ clip: Clip, bundle: Bundle = .main) throws -> URL {
        if clip.imported {
            let parts = clip.file.split(separator: ".")
            guard parts.count == 2, String(parts[0]) == clip.id,
                  ["wav", "mp3", "m4a", "aif", "aiff"].contains(String(parts[1])) else {
                throw RoadError.invalidSound
            }
            return root.appendingPathComponent(clip.file)
        }
        guard let url = bundle.url(forResource: clip.file, withExtension: nil) else {
            throw RoadError.missingSound
        }
        return url
    }
}
