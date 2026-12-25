import Foundation
import AVFoundation
import SwiftUI
import AppKit
import AppIntents
import WidgetKit

@main
struct Smoke {
    @MainActor
    static func main() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("RoadMuseTests-\(UUID())")
        defer { try? FileManager.default.removeItem(at: root) }
        var count = 0
        func expect(_ value: Bool, _ note: String) {
            precondition(value, note)
            count += 1
        }
        let disk = Disk(root: root)
        let studio = Studio(storage: disk)
        expect(studio.problem == nil && studio.garage.active == nil, "empty install")
        for style in CardStyle.allCases {
            var card = Design.sample(style)
            try studio.save(card, newPhoto: nil)
            expect(try disk.loadGarage().active == card, "round-trip \(style)")
            card.title = "第一次修改"
            try studio.save(card, newPhoto: nil)
            expect(studio.garage.active == card, "update \(style)")
        }
        expect(studio.garage.designs.count == CardStyle.allCases.count, "edit does not duplicate")
        studio.favorite(.coast)
        expect(try disk.loadGarage().favorites.contains(.coast), "favorite survives restart")
        let first = studio.garage.designs.last!
        studio.change { $0.select(first.id) }
        expect(try disk.loadGarage().active == first, "select previous")
        studio.change { $0.select(UUID()) }
        expect(studio.garage.active == first, "ignore invalid selection")
        studio.change { $0.remove(first.id) }
        expect(studio.garage.active == studio.garage.designs.first, "delete active")
        var bad = Design.sample(.plate)
        bad.title = "   "
        do { try studio.save(bad, newPhoto: nil); fatalError("blank title") }
        catch RoadError.noTitle { count += 1 }
        bad.title = "沪A·123456789😃"
        try studio.save(bad, newPhoto: nil)
        expect(studio.garage.active?.title.count == bad.titleLimit, "character limit")
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        let march = calendar.date(from: DateComponents(year: 2026, month: 3, day: 8, hour: 0))!
        let next = calendar.date(byAdding: .day, value: 1, to: march)!
        let d = Day(next, calendar: calendar)
        expect(d.days(from: march, calendar: calendar) == 1, "DST spring gap")
        expect(d.days(from: next, calendar: calendar) == 0, "today")
        expect(d.days(from: next.addingTimeInterval(86000 * 2), calendar: calendar) == -1, "past day")
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        expect(Day(d.date(in: calendar), calendar: calendar) == d, "calendar date after time-zone switch")
        let autumn = calendar.date(from: DateComponents(year: 2024, month: 2, day: 28))!
        let leap = Day(calendar.date(from: DateComponents(year: 2024, month: 3, day: 1))!, calendar: calendar)
        expect(leap.days(from: autumn, calendar: calendar) == 2, "leap year")

        for item in ["icon","coast","pup","summit"] {
            expect(Art.image(item) != nil, "bundled \(item)")
        }
        let raw = try Data(contentsOf: Bundle.main.url(forResource: "pup", withExtension: "png")!)
        let jpeg = try Art.prepare(raw)
        let decoded = Art.decode(jpeg)!
        expect(decoded.width == 640 && decoded.height == 640, "square thumbnail")
        expect(jpeg.prefix(2) == Data([0xff,0xd8]), "photo re-encoded")
        do { _ = try Art.prepare(Data([1,2,3])); fatalError("invalid photo") }
        catch RoadError.unreadablePhoto { count += 1 }
        try studio.save(.sample(.photo), newPhoto: jpeg)
        let original = studio.garage.active!
        var copy = original
        copy.id = UUID()
        try studio.save(copy, newPhoto: nil)
        studio.change { $0.remove(original.id) }
        expect(disk.photo(original.photo) == jpeg, "copy retains image")
        copy.photo = nil
        try studio.save(copy, newPhoto: nil)
        expect(disk.photo(original.photo) == nil, "remove last reference")
        for clip in Clip.presets {
            let url = try disk.clipURL(clip)
            let audio = try AVAudioPlayer(contentsOf: url)
            expect(abs(audio.duration - clip.duration) < 0.1, "duration \(clip.title)")
        }
        try studio.addSound(disk.clipURL(Clip.presets[0]), to: .connect)
        let custom = studio.sounds.tone(.connect)
        let customFile = try disk.clipURL(custom)
        expect(custom.imported && FileManager.default.fileExists(atPath: customFile.path), "sound copied")
        studio.assign(custom, to: .arrive)
        expect(try disk.loadSounds().tone(.arrive) == custom, "sound assignment")
        studio.deleteSound(custom)
        expect(studio.sounds.tone(.arrive).id == Moment.arrive.defaultTone, "revert imported")
        expect(!FileManager.default.fileExists(atPath: customFile.path), "delete audio")
        try disk.write(Data([0,1,2]), to: "bad.wav")
        do { try studio.addSound(root.appendingPathComponent("bad.wav"), to: .arrive); fatalError("invalid file") }
        catch RoadError.invalidSound { count += 1 }
        let tooBig = Data(count: 5_000_001)
        try disk.write(tooBig, to: "large.wav")
        do { try studio.addSound(root.appendingPathComponent("large.wav"), to: .arrive); fatalError("oversize file") }
        catch RoadError.invalidSound { count += 1 }
        for moment in Moment.allCases {
            expect(try disk.loadSounds().tone(moment).id == moment.defaultTone, "default \(moment)")
        }

        let expected = studio.garage.active!
        let another = studio.garage.designs.first { $0.id != expected.id }!
        let pinned = CardProvider.entry(disk: disk, pinnedID: another.id.uuidString)
        expect(pinned.design == another, "pinned widget selects saved design")
        expect(CardProvider.entry(disk: disk, pinnedID: nil).design == expected, "follow current work")
        expect(CardProvider.entry(disk: disk, pinnedID: UUID().uuidString).design == expected, "deleted pin fallback")
        expect(CardProvider.entry(disk: nil, pinnedID: nil).error, "missing group surfaced")
        for theme in Theme.allCases {
            expect(Illustration.all.filter { $0.theme == theme }.count == 2, "two illustrations per theme")
        }
        for artwork in Illustration.all {
            let image = Art.image(artwork.asset)
            expect(image?.alphaInfo == .premultipliedLast || image?.alphaInfo == .premultipliedFirst ||
                   image?.alphaInfo == .last || image?.alphaInfo == .first, "transparent artwork \(artwork.asset)")
        }
        let oldCard = Design.sample(.plate)
        let previousData = try JSONEncoder().encode(oldCard)
        expect(try JSONDecoder().decode(Design.self, from: previousData) == oldCard, "card without an illustrated layout")
        var newCard = Design.sample(.berry)
        newCard.illustratedLayout = .clock
        try studio.save(newCard, newPhoto: nil)
        let updated = CardProvider.entry(disk: disk, pinnedID: newCard.id.uuidString, now: march)
        expect(updated.design == newCard, "illustrated layout persists through shared container")
        let minuteEntries = CardProvider.schedule(updated, calendar: calendar).entries
        expect(minuteEntries.count == 61 && minuteEntries[1].date == march.addingTimeInterval(60), "new clock timeline")
        newCard.illustratedLayout = .countdown
        let dailyEntries = CardProvider.schedule(CardEntry(date: march, design: newCard, photo: nil), calendar: calendar).entries
        expect(dailyEntries.count == 8, "new countdown timeline")
        let flat = CardEntry(date: march, design: .sample(.plate), photo: nil)
        expect(CardProvider.schedule(flat).entries.count == 1, "static widget")
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        let moving = CardEntry(date: march, design: .sample(.countdown), photo: nil)
        let entries = CardProvider.schedule(moving, calendar: calendar).entries
        expect(entries.count == 8, "future timeline entries")
        expect(entries[1].date == next, "first midnight across DST")
        expect(entries.allSatisfy { calendar.component(.hour, from: $0.date) == 0 }, "local midnight schedule")
        try studio.save(.sample(.photo), newPhoto: jpeg)
        let withPhoto = CardProvider.entry(disk: disk, pinnedID: nil)
        expect(!withPhoto.error && withPhoto.photo != nil, "widget sees saved thumbnail")
        try FileManager.default.removeItem(at: disk.imageURL(withPhoto.design.photo!))
        expect(CardProvider.entry(disk: disk, pinnedID: nil).error, "missing photo")
        for moment in Moment.allCases {
            let result = try FetchRoadSound.file(for: moment, disk: disk)
            let wanted = try disk.clipURL(studio.sounds.tone(moment))
            expect(result.filename == wanted.lastPathComponent && result.type?.conforms(to: .audio) == true, "intent mime and name")
            expect(result.data == (try Data(contentsOf: wanted)), "audio file content")
        }
        try studio.addSound(disk.clipURL(Clip.presets[1]), to: .disconnect)
        let imported = try FetchRoadSound.file(for: .disconnect, disk: disk)
        expect(imported.filename == studio.sounds.tone(.disconnect).file, "shortcuts uses selected import")
        let broken = Data("corrupt".utf8)
        try disk.write(broken, to: "garage.json")
        let damaged = Studio(storage: disk)
        expect(damaged.problem != nil, "unreadable gallery creates error")
        damaged.favorite(.photo)
        expect(try Data(contentsOf: root.appendingPathComponent("garage.json")) == broken, "protect corrupt file")
        print("PASS — \(count) checks")
    }
}
