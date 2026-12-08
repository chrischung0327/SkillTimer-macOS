import Foundation

enum TimerMode: String, Codable, CaseIterable, Identifiable {
    case loop, once, alternate
    var id: Self { self }
    var title: String { switch self { case .loop: "循環"; case .once: "單次"; case .alternate: "雙階段" } }
}

struct Skill: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var seconds: Double
    var secondPhase: Double = 30
    var mode: TimerMode = .loop
    var countUp = false
    var key: Int
    var speaks = true
    var keyLabel: String?

    var shortcutTitle: String { ShortcutKey.title(for: key, customLabel: keyLabel) }
}

struct Profile: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var skills: [Skill]

    var nextSkillKey: Int? {
        ShortcutKey.skillDefaults.first { key in !skills.contains { $0.key == key } }
    }

    var skillsByShortcut: [Skill] {
        skills.sorted { left, right in
            if ShortcutKey.isFunctionKey(left.key) || ShortcutKey.isFunctionKey(right.key) { return left.key < right.key }
            let comparison = left.shortcutTitle.localizedStandardCompare(right.shortcutTitle)
            return comparison == .orderedSame ? left.key < right.key : comparison == .orderedAscending
        }
    }

    mutating func assignShortcut(_ key: Int, label: String? = nil, to id: UUID) -> Bool {
        guard ShortcutKey.isSkillKey(key), let index = skills.firstIndex(where: { $0.id == id }) else { return false }
        if let other = skills.firstIndex(where: { $0.key == key && $0.id != id }) {
            skills[other].key = skills[index].key
            skills[other].keyLabel = skills[index].keyLabel
        }
        skills[index].key = key
        skills[index].keyLabel = label
        return true
    }

    static let starter = Profile(name: "首領技能", skills: [
        Skill(name: "魅惑", seconds: 90, key: 1), Skill(name: "白蛇", seconds: 150, key: 2),
        Skill(name: "黑雷", seconds: 30, key: 3), Skill(name: "反盾", seconds: 110, key: 4),
        Skill(name: "活屍", seconds: 120, key: 5), Skill(name: "小怪", seconds: 185, key: 6),
        Skill(name: "聖盾", seconds: 75, key: 7)
    ])
}

struct OverlayPosition: Codable, Equatable {
    var x: Double
    var y: Double
}

enum ShortcutMode: String, Codable { case shared, exclusive }

struct SharedGame: Codable, Equatable {
    let name: String
    let identityURL: URL?
    let bundleIdentifier: String?

    func matches(url: URL?, bundle: String?) -> Bool {
        if let identityURL { return url?.standardizedFileURL == identityURL }
        return bundleIdentifier != nil && bundleIdentifier == bundle
    }
}

struct Preferences: Codable, Equatable {
    var profiles = [Profile.starter]
    var selected = Profile.starter.id
    var globalKeys = false
    var shortcutMode: ShortcutMode?
    var sharedGame: SharedGame?
    var voice = true
    var compact = true
    var overlaySizePercent: Int?
    var overlayTransparencyPercent: Int?
    var overlayPosition: OverlayPosition?

    var effectiveShortcutMode: ShortcutMode { shortcutMode ?? .shared }

    // Older settings only indicate that exclusive shortcuts were enabled in the old UI.
    var shortcutsRequested: Bool { shortcutMode != nil && globalKeys }

    static let overlaySizeRange = 60...180
    static let overlayTransparencyRange = 0...90

    var overlaySize: Int {
        min(max(overlaySizePercent ?? (compact ? 100 : 130), Self.overlaySizeRange.lowerBound), Self.overlaySizeRange.upperBound)
    }

    var overlayTransparency: Int {
        min(max(overlayTransparencyPercent ?? 5, Self.overlayTransparencyRange.lowerBound), Self.overlayTransparencyRange.upperBound)
    }
}

struct TimerReading: Equatable {
    var seconds: Int
    var remaining: Double
    var fraction: Double
    var phase: Int
    var running: Bool
    var completed: Bool

    var approaching: Bool { running && remaining <= 5 }

    static func == (left: Self, right: Self) -> Bool {
        left.seconds == right.seconds && left.phase == right.phase &&
        left.running == right.running && left.completed == right.completed &&
        left.approaching == right.approaching
    }
}

struct SkillWarning {
    let id: UUID
    let name: String
    let deadline: TimeInterval
}

struct TimerCore {
    private struct Run {
        let start: TimeInterval
        var announcedPhase: Int?
    }

    private var runs: [UUID: Run] = [:]

    mutating func start(_ skill: Skill, at time: TimeInterval) {
        runs[skill.id] = Run(start: time)
    }

    mutating func stop(_ id: UUID) { runs.removeValue(forKey: id) }
    mutating func reset() { runs.removeAll() }

    func reading(_ skill: Skill, at time: TimeInterval) -> TimerReading {
        snapshot(skill, at: time).reading
    }

    mutating func tick(_ skills: [Skill], at time: TimeInterval) -> [SkillWarning] {
        var warnings: [SkillWarning] = []
        for skill in skills where skill.speaks {
            guard let run = runs[skill.id] else { continue }
            let (reading, segment) = snapshot(skill, at: time)
            guard reading.approaching, reading.remaining >= 4.4,
                  run.announcedPhase != segment else { continue }
            runs[skill.id]?.announcedPhase = segment
            warnings.append(SkillWarning(id: skill.id, name: skill.name, deadline: time + reading.remaining))
        }
        return warnings
    }

    private func snapshot(_ skill: Skill, at time: TimeInterval) -> (reading: TimerReading, segment: Int) {
        let length = max(1, skill.seconds)
        guard let run = runs[skill.id] else {
            return (TimerReading(seconds: skill.countUp ? 0 : Int(ceil(length)), remaining: length,
                                 fraction: 1, phase: 1, running: false, completed: false), 0)
        }
        let elapsed = max(0, time - run.start)
        let roundTwo = max(1, skill.secondPhase)
        let period = skill.mode == .alternate ? length + roundTwo : length
        let cycle = skill.mode == .once ? 0 : Int(elapsed / period)
        let offset = elapsed - Double(cycle) * period
        let phase = skill.mode == .alternate && offset >= length ? 2 : 1
        let span = phase == 2 ? roundTwo : length
        let remaining = max(0, span - (phase == 2 ? offset - length : offset))
        let seconds = skill.countUp ? Int(floor(span - remaining)) : Int(ceil(remaining))
        return (TimerReading(seconds: seconds, remaining: remaining, fraction: remaining / span,
                             phase: phase, running: remaining > 0, completed: remaining == 0),
                cycle * 2 + phase)
    }
}
