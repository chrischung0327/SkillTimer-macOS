import AppKit
import Carbon.HIToolbox

enum ShortcutKey {
    static let skillDefaults = Array(1...9)
    static let pause = 10
    static let reset = 11
    static let resetFallback = 12
    static let commands = [pause, reset, resetFallback]

    private static let functionCodes = [
        kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9,
        kVK_F10, kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20
    ]
    // Keep the saved F1–F12 identifiers compatible with earlier releases.
    private static let customOffset = 256
    private static let excludedCodes = [
        kVK_Command, kVK_RightCommand, kVK_Option, kVK_RightOption,
        kVK_Control, kVK_RightControl, kVK_CapsLock, kVK_Function, kVK_VolumeUp, kVK_VolumeDown, kVK_Mute
    ]

    static func identifier(for event: NSEvent) -> Int? {
        let modifiers: NSEvent.ModifierFlags = [.command, .option, .control, .shift]
        guard event.modifierFlags.intersection(modifiers).isEmpty else { return nil }
        return identifier(for: Int(event.keyCode))
    }

    static func identifier(for code: Int) -> Int? {
        guard (0...127).contains(code), !excludedCodes.contains(code) else { return nil }
        return functionCodes.firstIndex(of: code).map { $0 + 1 } ?? (customOffset + code)
    }

    static func virtualCode(for key: Int) -> Int? {
        if isFunctionKey(key) { return functionCodes[key - 1] }
        guard (customOffset...(customOffset + 127)).contains(key) else { return nil }
        let code = key - customOffset
        return identifier(for: code) == key ? code : nil
    }

    static func isSkillKey(_ key: Int) -> Bool {
        !commands.contains(key) && virtualCode(for: key) != nil
    }

    static func isShift(_ code: Int) -> Bool { code == kVK_Shift || code == kVK_RightShift }

    static func shiftIsDown(code: Int, flags: UInt64) -> Bool? {
        guard isShift(code) else { return nil }
        // Device-specific Shift flags from IOKit distinguish the two physical keys.
        let mask: UInt64 = code == kVK_Shift ? 0x02 : 0x04
        return flags & mask != 0
    }

    static func isFunctionKey(_ key: Int) -> Bool { (1...functionCodes.count).contains(key) }

    static func title(for key: Int, customLabel: String? = nil) -> String {
        if isFunctionKey(key) { return "F\(key)" }
        return customLabel ?? "按鍵 \(key - customOffset)"
    }

    static func label(for event: NSEvent) -> String? {
        switch Int(event.keyCode) {
        case kVK_Shift: return "左 Shift"
        case kVK_RightShift: return "右 Shift"
        case kVK_Space: return "空白鍵"
        case kVK_Return: return "Return"
        case kVK_ANSI_KeypadEnter: return "數字區 Enter"
        case kVK_Tab: return "Tab"
        case kVK_Escape: return "Esc"
        case kVK_Delete: return "Delete"
        case kVK_ForwardDelete: return "向前刪除"
        case kVK_LeftArrow: return "←"
        case kVK_RightArrow: return "→"
        case kVK_UpArrow: return "↑"
        case kVK_DownArrow: return "↓"
        case kVK_Home: return "Home"
        case kVK_End: return "End"
        case kVK_PageUp: return "Page Up"
        case kVK_PageDown: return "Page Down"
        default:
            guard let text = event.charactersIgnoringModifiers, !text.isEmpty,
                  text.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) && !(0xF700...0xF8FF).contains($0.value) })
            else { return nil }
            return event.modifierFlags.contains(.numericPad) ? "數字區 " + text.uppercased() : text.uppercased()
        }
    }
}
