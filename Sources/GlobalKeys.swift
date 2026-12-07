import AppKit
import Carbon.HIToolbox

@MainActor
final class GlobalKeys {
    private static let signature: OSType = 0x534B544D
    private var handler: EventHandlerRef?
    private var registrations: [Int: EventHotKeyRef] = [:]
    private var skillKeys: [Int] = []
    private var action: ((Int) -> Void)?

    func enable(skillKeys: [Int], action: @escaping (Int) -> Void) -> (active: Set<Int>, unavailable: [Int])? {
        disable()
        self.action = action
        self.skillKeys = skillKeys
        let target = GetApplicationEventTarget()
        var event = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let owner = Unmanaged.passUnretained(self).toOpaque()
        let status = InstallEventHandler(target, { _, event, user in
            guard let event, let user else { return OSStatus(eventNotHandledErr) }
            var key = EventHotKeyID()
            guard GetEventParameter(event, OSType(kEventParamDirectObject), OSType(typeEventHotKeyID),
                                    nil, MemoryLayout<EventHotKeyID>.size, nil, &key) == noErr,
                  key.signature == 0x534B544D else { return OSStatus(eventNotHandledErr) }
            let owner = Unmanaged<GlobalKeys>.fromOpaque(user).takeUnretainedValue()
            let index = Int(key.id)
            DispatchQueue.main.async { owner.action?(index) }
            return noErr
        }, 1, &event, owner, &handler)
        guard status == noErr else {
            disable()
            return nil
        }

        return retryUnavailable()
    }

    func retryUnavailable() -> (active: Set<Int>, unavailable: [Int]) {
        guard handler != nil else { return ([], []) }

        var unavailable = (skillKeys + [ShortcutKey.pause, ShortcutKey.reset]).filter { !register($0) }
        if registrations[ShortcutKey.reset] != nil {
            if let fallback = registrations.removeValue(forKey: ShortcutKey.resetFallback) {
                UnregisterEventHotKey(fallback)
            }
        } else if !register(ShortcutKey.resetFallback) {
            unavailable.append(ShortcutKey.resetFallback)
        }
        return (Set(registrations.keys), unavailable)
    }

    private func register(_ number: Int) -> Bool {
        if registrations[number] != nil { return true }
        guard let code = ShortcutKey.virtualCode(for: number), !ShortcutKey.isShift(code) else { return false }
        var registration: EventHotKeyRef?
        let key = EventHotKeyID(signature: Self.signature, id: UInt32(number))
        guard RegisterEventHotKey(UInt32(code), 0, key, GetApplicationEventTarget(),
                                  UInt32(kEventHotKeyExclusive), &registration) == noErr,
              let registration else { return false }
        registrations[number] = registration
        return true
    }

    func disable() {
        registrations.values.forEach { UnregisterEventHotKey($0) }
        registrations.removeAll()
        skillKeys.removeAll()
        if let handler { RemoveEventHandler(handler) }
        handler = nil
        action = nil
    }
}
