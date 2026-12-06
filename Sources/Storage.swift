import Foundation

enum Storage {
    static let library = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
    static let file = library.appendingPathComponent("Skill Timer/preferences.json")

    static func load() -> Preferences {
        if let data = try? Data(contentsOf: file),
           var preferences = try? JSONDecoder().decode(Preferences.self, from: data) {
            preferences.profiles = preferences.profiles.map(remappingFormerShortcuts).filter(valid)
            if let first = preferences.profiles.first {
                if !preferences.profiles.contains(where: { $0.id == preferences.selected }) { preferences.selected = first.id }
                return preferences
            }
        }
        return legacyPreferences() ?? Preferences()
    }

    static func save(_ preferences: Preferences) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(preferences).write(to: file, options: .atomic)
    }

    static func readProfile(_ data: Data) throws -> Profile {
        if let decoded = try? JSONDecoder().decode(Profile.self, from: data) {
            let profile = remappingFormerShortcuts(decoded)
            guard valid(profile) else { throw CocoaError(.fileReadCorruptFile) }
            return Profile(name: profile.name, skills: profile.skills.map {
                var skill = $0
                skill.id = UUID()
                return skill
            })
        }
        let json = try JSONSerialization.jsonObject(with: data)
        if let raw = json as? [String: Any], let profile = legacyProfile(raw) { return profile }
        throw CocoaError(.fileReadCorruptFile)
    }

    static func remappingFormerShortcuts(_ profile: Profile) -> Profile {
        var updated = profile
        for index in updated.skills.indices where (10...12).contains(updated.skills[index].key) {
            updated.skills[index].key -= 3
        }
        return updated
    }

    static func valid(_ profile: Profile) -> Bool {
        !profile.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        (1...ShortcutKey.skillDefaults.count).contains(profile.skills.count) &&
        Set(profile.skills.map(\.id)).count == profile.skills.count &&
        Set(profile.skills.map(\.key)).count == profile.skills.count &&
        profile.skills.allSatisfy {
            !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            (1...86_400).contains($0.seconds) && (1...86_400).contains($0.secondPhase) &&
            ShortcutKey.isSkillKey($0.key)
        }
    }

    private static func legacyPreferences() -> Preferences? {
        let source = library.appendingPathComponent("Countdown Timer Plus/countdown_config.json")
        guard let data = try? Data(contentsOf: source),
              let raw = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let profiles = raw["profiles"] as? [Any],
              let index = raw["active_profile"] as? Int, profiles.indices.contains(index),
              let selected = profiles[index] as? [String: Any], let profile = legacyProfile(selected) else { return nil }
        // The prior project's bundled profiles and media stay in that app.
        // Import only the six skills supplied by the user for this project.
        let originalSkills = Profile.starter.skills.filter { $0.key <= 6 }
        guard Set(profile.skills.map(\.name)) == Set(originalSkills.map(\.name)) else { return nil }
        var preferences = Preferences(profiles: [profile], selected: profile.id)
        preferences.globalKeys = raw["mac_dedicated_keys"] as? Bool ?? false
        if let overlay = raw["overlay"] as? [String: Any] {
            preferences.compact = overlay["compact"] as? Bool ?? true
            if let x = overlay["x"] as? Double, let y = overlay["y"] as? Double, x.isFinite, y.isFinite {
                preferences.overlayPosition = OverlayPosition(x: x, y: y)
            }
        }
        return preferences
    }

    private static func legacyProfile(_ raw: [String: Any]) -> Profile? {
        guard let name = raw["name"] as? String, let timers = raw["timers"] as? [[String: Any]], (1...ShortcutKey.skillDefaults.count).contains(timers.count) else { return nil }
        let skills = timers.enumerated().compactMap { index, timer -> Skill? in
            guard let label = timer["timer_name"] as? String, let duration = timer["time1"] as? Double else { return nil }
            let mode: TimerMode = switch timer["mode"] as? String { case "dual": .alternate; case "stop": .once; default: .loop }
            let key = (timer["key"] as? String).flatMap { $0.hasPrefix("F") ? Int($0.dropFirst()) : nil } ?? ShortcutKey.skillDefaults[index]
            let sound = timer["sound1"] as? [String: Any]
            return Skill(name: label, seconds: duration, secondPhase: timer["time2"] as? Double ?? 30,
                         mode: mode, countUp: timer["direction"] as? String == "countup",
                         key: key, speaks: sound?["file"] is String)
        }
        let profile = remappingFormerShortcuts(Profile(name: name, skills: skills))
        return skills.count == timers.count && valid(profile) ? profile : nil
    }
}
