import SwiftUI
import WidgetKit
import AVFoundation

@MainActor
final class Studio: ObservableObject {
    @Published private(set) var garage = Garage()
    @Published private(set) var sounds = SoundBoard()
    @Published var problem: String?
    @Published var playing: String?
    private var player: AVAudioPlayer?
    private var stopTask: Task<Void, Never>?
    private var disk: Disk?
    private var canWriteCards = false
    private var canWriteSounds = false
    private let photos = NSCache<NSUUID, CGImage>()

    init(storage: Disk? = nil) {
        do {
            let location = try storage ?? Disk.shared()
            disk = location
            do {
                garage = try location.loadGarage()
                canWriteCards = true
            } catch { problem = "无法读取作品库，已保留原文件。\n" + error.localizedDescription }
            do {
                sounds = try location.loadSounds()
                canWriteSounds = true
            } catch { problem = "无法读取提示音设置，已保留原文件。\n" + error.localizedDescription }
        } catch { problem = error.localizedDescription }
        photos.countLimit = 12
    }

    func photo(_ id: UUID?) -> CGImage? {
        guard let id else { return nil }
        if let cached = photos.object(forKey: id as NSUUID) { return cached }
        guard let image = Art.decode(disk?.photo(id)) else { return nil }
        photos.setObject(image, forKey: id as NSUUID)
        return image
    }

    private func write(_ next: Garage) throws {
        guard let disk else { throw RoadError.missingGroup }
        guard canWriteCards else { throw CocoaError(.fileReadCorruptFile) }
        try disk.save(next, previous: garage)
        #if os(iOS)
        if next.activeID != garage.activeID || next.designs != garage.designs {
            WidgetCenter.shared.reloadTimelines(ofKind: Disk.kind)
        }
        #endif
        garage = next
    }

    func save(_ draft: Design, newPhoto: Data?) throws {
        guard let disk else { throw RoadError.missingGroup }
        var card = draft
        card.title = String(card.title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(card.titleLimit))
        card.detail = String(card.detail.trimmingCharacters(in: .whitespacesAndNewlines).prefix(18))
        guard !card.showText || !card.title.isEmpty else { throw RoadError.noTitle }
        if let newPhoto {
            let id = UUID()
            try disk.write(newPhoto, to: disk.imageURL(id).lastPathComponent)
            card.photo = id
        }
        var next = garage
        next.save(card)
        do { try write(next) } catch {
            if newPhoto != nil, let id = card.photo { try? FileManager.default.removeItem(at: disk.imageURL(id)) }
            throw error
        }
    }

    func change(_ update: (inout Garage) -> Void) {
        var next = garage
        update(&next)
        do { try write(next) } catch { problem = error.localizedDescription }
    }

    func favorite(_ style: CardStyle) {
        change {
            if $0.favorites.contains(style) { $0.favorites.remove(style) }
            else { $0.favorites.insert(style) }
        }
    }

    private func write(_ board: SoundBoard) throws {
        guard let disk else { throw RoadError.missingGroup }
        guard canWriteSounds else { throw CocoaError(.fileReadCorruptFile) }
        try disk.save(board)
        sounds = board
    }

    func assign(_ clip: Clip, to moment: Moment) {
        var next = sounds
        next.selection[moment.rawValue] = clip.id
        do { try write(next) } catch { problem = error.localizedDescription }
    }

    func addSound(_ url: URL, to moment: Moment) throws {
        guard let disk else { throw RoadError.missingGroup }
        let secure = url.startAccessingSecurityScopedResource()
        defer { if secure { url.stopAccessingSecurityScopedResource() } }
        let ext = url.pathExtension.lowercased()
        guard ["wav","m4a","mp3","aif","aiff"].contains(ext),
              let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > 0, size <= 5_000_000
        else { throw RoadError.invalidSound }
        let data = try Data(contentsOf: url)
        guard let check = try? AVAudioPlayer(data: data), check.duration > 0, check.duration <= 15.0,
              check.prepareToPlay() else { throw RoadError.invalidSound }
        let id = UUID().uuidString
        let clip = Clip(id: id, title: String(url.deletingPathExtension().lastPathComponent.prefix(32)),
                        file: "\(id).\(ext)", duration: check.duration)
        var next = sounds
        next.imports.append(clip)
        next.selection[moment.rawValue] = clip.id
        let target = try disk.clipURL(clip)
        try disk.write(data, to: clip.file)
        do { try write(next) } catch {
            try? FileManager.default.removeItem(at: target)
            throw error
        }
    }

    func deleteSound(_ clip: Clip) {
        guard clip.imported, let disk else { return }
        if playing == clip.id { stop() }
        var next = sounds
        next.remove(clip)
        do {
            let url = try disk.clipURL(clip)
            try write(next)
            try FileManager.default.removeItem(at: url)
        } catch { problem = error.localizedDescription }
    }

    func toggle(_ clip: Clip) {
        let wasPlaying = playing == clip.id
        stop()
        guard !wasPlaying else { return }
        do {
            guard let disk else { throw RoadError.missingGroup }
            let candidate = try AVAudioPlayer(contentsOf: disk.clipURL(clip))
            #if os(iOS)
            try AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            #endif
            guard candidate.play() else { throw RoadError.invalidSound }
            player = candidate
            playing = clip.id
            stopTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(candidate.duration + 0.15))
                if !Task.isCancelled { self?.stop() }
            }
        } catch { stop(); problem = error.localizedDescription }
    }

    func stop() {
        stopTask?.cancel()
        player?.stop()
        player = nil
        playing = nil
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        #endif
    }
}
