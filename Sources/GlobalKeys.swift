import AppKit
import Carbon.HIToolbox

@MainActor
final class GlobalKeys {
    private static let signature: OSType = 0x534B544D
    private var handler: EventHandlerRef?
    private var registrations: [EventHotKeyRef] = []
    private var action: ((Int) -> Void)?

    func enable(skillKeys: [Int], action: @escaping (Int) -> Void) -> (active: Set<Int>, unavailable: [Int])? {
        disable()
        self.action = action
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

        var active = Set<Int>()
        var unavailable: [Int] = []
        for number in skillKeys + ShortcutKey.commands {
            guard let code = ShortcutKey.virtualCode(for: number) else {
                unavailable.append(number)
                continue
            }
            var registration: EventHotKeyRef?
            let key = EventHotKeyID(signature: Self.signature, id: UInt32(number))
            guard RegisterEventHotKey(UInt32(code), 0, key, target, UInt32(kEventHotKeyExclusive), &registration) == noErr,
                  let registration else {
                unavailable.append(number)
                continue
            }
            registrations.append(registration)
            active.insert(number)
        }
        return (active, unavailable)
    }

    func disable() {
        registrations.forEach { UnregisterEventHotKey($0) }
        registrations.removeAll()
        if let handler { RemoveEventHandler(handler) }
        handler = nil
        action = nil
    }
}
