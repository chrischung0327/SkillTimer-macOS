import Foundation

struct WarningQueue {
    private var pending: [SkillWarning] = []

    mutating func add(_ warnings: [SkillWarning], at time: TimeInterval) {
        pending.removeAll { $0.deadline <= time }
        for warning in warnings where warning.deadline > time {
            cancel(warning.id)
            pending.append(warning)
        }
    }

    mutating func next(at time: TimeInterval) -> String? {
        pending.removeAll { $0.deadline <= time }
        guard let first = pending.min(by: { $0.deadline < $1.deadline }) else { return nil }
        let group = pending.filter { $0.deadline - first.deadline <= skillWarningMergeWindow }
        let ids = Set(group.map(\.id))
        pending.removeAll { ids.contains($0.id) }

        let names = group.map(\.name).joined(separator: "、")
        let remaining = min(5, Int(ceil(first.deadline - time)))
        let seconds = ["", "一", "二", "三", "四", "五"]
        return remaining == 1 ? "\(names)，快到了。" : "\(names)，\(seconds[remaining])秒後。"
    }

    mutating func cancel(_ id: UUID) { pending.removeAll { $0.id == id } }
    mutating func discard() { pending.removeAll() }
}
