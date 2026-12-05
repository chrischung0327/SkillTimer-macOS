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
}

struct Profile: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var skills: [Skill]

    static let starter = Profile(name: "首領技能", skills: [
        Skill(name: "魅惑", seconds: 90, key: 1), Skill(name: "白蛇", seconds: 150, key: 2),
        Skill(name: "黑雷", seconds: 30, key: 3), Skill(name: "反盾", seconds: 110, key: 4),
        Skill(name: "活屍", seconds: 120, key: 5), Skill(name: "小怪", seconds: 185, key: 6)
    ])
}

struct OverlayPosition: Codable, Equatable {
    var x: Double
    var y: Double
}

struct Preferences: Codable, Equatable {
    var profiles = [Profile.starter]
    var selected = Profile.starter.id
    var globalKeys = false
    var voice = true
    var compact = true
    var overlayPosition: OverlayPosition?
}

struct TimerReading: Equatable {
    var seconds: Int
    var remaining: Double
    var fraction: Double
    var phase: Int
    var running: Bool
    var completed: Bool

    static func == (left: Self, right: Self) -> Bool {
        left.seconds == right.seconds && left.phase == right.phase &&
        left.running == right.running && left.completed == right.completed
    }
}

let skillWarningMergeWindow: TimeInterval = 0.35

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
        let upcoming = skills.compactMap { skill -> (Skill, Int, TimeInterval)? in
            guard skill.speaks, let run = runs[skill.id] else { return nil }
            let (reading, segment) = snapshot(skill, at: time)
            guard reading.running, (4.4...(5 + skillWarningMergeWindow)).contains(reading.remaining),
                  run.announcedPhase != segment else { return nil }
            return (skill, segment, reading.remaining)
        }
        guard let next = upcoming.map({ $0.2 }).min(), next <= 5 else { return [] }
        // Include skills with nearly the same deadline without delaying the first warning.
        return upcoming.compactMap { skill, segment, remaining in
            guard remaining <= 5 || remaining - next <= skillWarningMergeWindow else { return nil }
            runs[skill.id]?.announcedPhase = segment
            return SkillWarning(id: skill.id, name: skill.name, deadline: time + remaining)
        }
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
