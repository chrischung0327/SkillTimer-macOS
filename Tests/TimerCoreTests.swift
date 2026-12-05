import Foundation

@main
struct Tests {
    static func main() throws {
        var core = TimerCore()
        let skill = Skill(name: "魅惑", seconds: 90, key: 1)
        core.start(skill, at: 100)
        assert(core.reading(skill, at: 100).seconds == 90)
        assert(core.tick([skill], at: 184.9).isEmpty)
        let warning = core.tick([skill], at: 185.05)
        assert(warning.count == 1 && warning[0].name == skill.name && warning[0].deadline == 190)
        assert(core.tick([skill], at: 185.2).isEmpty)
        assert(core.tick([skill], at: 187).isEmpty)
        assert(core.reading(skill, at: 190).seconds == 90)
        assert(core.tick([skill], at: 275).count == 1)
        assert(core.tick([skill], at: 365.9).isEmpty, "skip stale warnings when resuming after the lead window")
        core.stop(skill.id)
        assert(core.tick([skill], at: 455).isEmpty)

        let once = Skill(name: "白蛇", seconds: 30, mode: .once, key: 2)
        core.start(once, at: 200)
        assert(core.tick([once], at: 225).count == 1)
        assert(core.reading(once, at: 230).completed)
        assert(core.tick([once], at: 255).isEmpty)

        let dual = Skill(name: "黑雷", seconds: 30, secondPhase: 20, mode: .alternate, countUp: true, key: 3)
        core.start(dual, at: 300)
        assert(core.reading(dual, at: 308).seconds == 8)
        assert(core.tick([dual], at: 325).count == 1)
        assert(core.reading(dual, at: 331).phase == 2)
        assert(core.tick([dual], at: 345).count == 1)

        let legacy = """
        {"name":"Boss skills","timers":[{"timer_name":"小怪","time1":185,"key":"F6","mode":"loop","sound1":{"file":"legacy"}}]}
        """
        let profile = try Storage.readProfile(Data(legacy.utf8))
        assert(profile.skills.first?.name == "小怪" && profile.skills.first?.key == 6)
        assert(profile.skills.first?.seconds == 185 && profile.skills.first?.speaks == true)
        let copy = try Storage.readProfile(JSONEncoder().encode(profile))
        assert(copy.name == profile.name && copy.id != profile.id)
        assert(!Storage.valid(Profile(name: "Duplicates", skills: [skill, skill])))
        core.reset()
        core.start(skill, at: 100)
        core.start(once, at: 160.25)
        let near = core.tick([skill, once], at: 185)
        assert(near.map(\.name) == ["魅惑", "白蛇"], "near-simultaneous timers are announced together")
        assert(core.tick([skill, once], at: 185.3).isEmpty)

        let first = SkillWarning(id: skill.id, name: "魅惑", deadline: 305)
        let simultaneous = SkillWarning(id: once.id, name: "白蛇", deadline: 305.25)
        var queue = WarningQueue()
        queue.add([first, simultaneous], at: 300)
        assert(queue.next(at: 300) == "魅惑、白蛇，五秒後。")
        assert(queue.next(at: 300) == nil)

        let staggered = SkillWarning(id: once.id, name: "白蛇", deadline: 306)
        queue.add([staggered, first], at: 301)
        assert(queue.next(at: 301) == "魅惑，四秒後。")
        assert(queue.next(at: 303) == "白蛇，三秒後。")

        queue.add([first, staggered], at: 301)
        queue.cancel(first.id)
        assert(queue.next(at: 305.2) == "白蛇，快到了。")
        queue.add([first], at: 302)
        assert(queue.next(at: 306) == nil)
        print("Passed timer, warning, mode, repeat, stale alert and profile import and overlapping voice checks.")
    }
}
