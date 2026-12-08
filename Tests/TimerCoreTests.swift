import AppKit
import Carbon.HIToolbox
import Foundation

@main
struct Tests {
    static func main() throws {
        var oldPreferences = try JSONDecoder().decode(Preferences.self, from: JSONEncoder().encode(Preferences(compact: false)))
        assert(oldPreferences.overlaySize == 130 && oldPreferences.overlayTransparency == 5)
        oldPreferences.overlaySizePercent = 175
        oldPreferences.overlayTransparencyPercent = 60
        let appearance = try JSONDecoder().decode(Preferences.self, from: JSONEncoder().encode(oldPreferences))
        assert(appearance.overlaySize == 175 && appearance.overlayTransparency == 60)
        oldPreferences.overlaySizePercent = 999
        oldPreferences.overlayTransparencyPercent = -10
        assert(oldPreferences.overlaySize == 180 && oldPreferences.overlayTransparency == 0)

        let legacyKeys = Preferences(globalKeys: true)
        let migratedKeys = try JSONDecoder().decode(Preferences.self, from: JSONEncoder().encode(legacyKeys))
        assert(migratedKeys.effectiveShortcutMode == .shared && !migratedKeys.shortcutsRequested)
        let url = URL(fileURLWithPath: "/Applications/Test Game.app")
        let target = SharedGame(name: "Test Game", identityURL: url, bundleIdentifier: "example.game")
        let sharedKeys = Preferences(globalKeys: true, shortcutMode: .shared, sharedGame: target)
        let restoredKeys = try JSONDecoder().decode(Preferences.self, from: JSONEncoder().encode(sharedKeys))
        assert(restoredKeys.shortcutsRequested && restoredKeys.sharedGame == target)
        assert(restoredKeys.sharedGame?.matches(url: url, bundle: "example.game") == true)
        assert(restoredKeys.sharedGame?.matches(url: URL(fileURLWithPath: "/Applications/Other.app"),
                                                 bundle: "example.game") == false)
        assert(Preferences(globalKeys: true, shortcutMode: .exclusive).shortcutsRequested)
        assert(!Preferences(globalKeys: false, shortcutMode: .shared, sharedGame: target).shortcutsRequested)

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
        var expanded = Profile.starter
        let shield = expanded.skills.removeLast()
        assert(shield.name == "聖盾" && shield.seconds == 75 && shield.key == 7)
        assert(Storage.valid(expanded) && expanded.nextSkillKey == 7)
        expanded.skills.insert(shield, at: 0)
        assert(expanded.skillsByShortcut.map(\.key) == Array(1...7))
        let swapped = expanded.assignShortcut(1, to: shield.id)
        assert(swapped)
        assert(expanded.skillsByShortcut.first?.id == shield.id)
        assert(expanded.skillsByShortcut.last?.name == "魅惑")
        assert(Storage.valid(expanded) && expanded.nextSkillKey == 8)
        for key in [8, 9] {
            expanded.skills.append(Skill(name: "技能", seconds: 60, key: key))
        }
        assert(Storage.valid(expanded) && expanded.nextSkillKey == nil)
        var formerProfile = expanded
        for index in formerProfile.skills.indices where formerProfile.skills[index].key >= 7 {
            formerProfile.skills[index].key += 3
        }
        assert(!Storage.valid(formerProfile), "F10–F12 remain reserved for app commands")
        let imported = try Storage.readProfile(JSONEncoder().encode(formerProfile))
        assert(imported.skillsByShortcut.map(\.key) == Array(1...9))
        assert(imported.skillsByShortcut.map(\.name) == expanded.skillsByShortcut.map(\.name))
        assert(Storage.remappingFormerShortcuts(formerProfile) == expanded)

        let pressG = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0,
                                     windowNumber: 0, context: nil, characters: "g", charactersIgnoringModifiers: "g",
                                     isARepeat: false, keyCode: UInt16(kVK_ANSI_G))!
        let pressCommandG = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command, timestamp: 0,
                                            windowNumber: 0, context: nil, characters: "g", charactersIgnoringModifiers: "g",
                                            isARepeat: false, keyCode: UInt16(kVK_ANSI_G))!
        let customKey = ShortcutKey.identifier(for: pressG)!
        assert(ShortcutKey.label(for: pressG) == "G")
        assert(ShortcutKey.identifier(for: pressCommandG) == nil)
        let numpadKey = ShortcutKey.identifier(for: kVK_ANSI_Keypad1)!
        assert(numpadKey != ShortcutKey.identifier(for: kVK_ANSI_1))
        assert(ShortcutKey.identifier(for: kVK_F10) == ShortcutKey.pause)
        assert(!ShortcutKey.isSkillKey(ShortcutKey.pause))
        let leftShift = ShortcutKey.identifier(for: kVK_Shift)!
        let rightShift = ShortcutKey.identifier(for: kVK_RightShift)!
        assert(leftShift != rightShift && ShortcutKey.isSkillKey(leftShift))
        let bothShifts: UInt64 = CGEventFlags.maskShift.rawValue | 0x06
        let rightOnly: UInt64 = CGEventFlags.maskShift.rawValue | 0x04
        assert(ShortcutKey.shiftIsDown(code: kVK_Shift, flags: bothShifts) == true)
        assert(ShortcutKey.shiftIsDown(code: kVK_Shift, flags: rightOnly) == false)
        assert(ShortcutKey.shiftIsDown(code: kVK_RightShift, flags: rightOnly) == true)
        assert(ShortcutKey.shiftIsDown(code: kVK_ANSI_G, flags: bothShifts) == nil)
        assert(ShortcutKey.virtualCode(for: customKey) == kVK_ANSI_G)

        var customProfile = Profile.starter
        let firstSkill = customProfile.skills[0].id
        let secondSkill = customProfile.skills[1].id
        assert(customProfile.assignShortcut(customKey, label: "G", to: firstSkill))
        assert(customProfile.assignShortcut(numpadKey, label: "數字區 1", to: secondSkill))
        assert(customProfile.assignShortcut(customKey, label: "G", to: secondSkill))
        assert(customProfile.skills[0].shortcutTitle == "數字區 1")
        assert(customProfile.skills[1].shortcutTitle == "G")
        assert(!customProfile.assignShortcut(ShortcutKey.pause, to: firstSkill))
        assert(Storage.valid(customProfile))
        let restoredCustom = try Storage.readProfile(JSONEncoder().encode(customProfile))
        assert(restoredCustom.skills.map(\.shortcutTitle) == customProfile.skills.map(\.shortcutTitle))


        core.reset()
        core.start(skill, at: 100)
        core.start(once, at: 160.25)
        let near = core.tick([skill, once], at: 185)
        assert(near.map(\.name) == ["魅惑"], "the first warning starts on its own deadline")
        let next = core.tick([skill, once], at: 185.25)
        assert(next.map(\.name) == ["白蛇"], "a nearby timer gets its own warning")

        core.reset()
        core.start(skill, at: 100)
        core.start(once, at: 160)
        let simultaneous = core.tick([skill, once], at: 185)
        assert(simultaneous.map(\.name) == ["魅惑", "白蛇"])
        assert(simultaneous.allSatisfy { $0.deadline == 190 })
        assert(core.tick([skill, once], at: 185.1).isEmpty)
        assert(core.reading(skill, at: 184.99).approaching == false)
        assert(core.reading(skill, at: 185).approaching)
        assert(!core.reading(skill, at: 190).approaching)

        print("Passed timer, warning, mode, repeat, stale alert and profile import, custom shortcuts, and overlapping voice checks.")
    }
}
