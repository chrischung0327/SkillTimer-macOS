import AppKit
import Carbon.HIToolbox

@MainActor
final class GlobalKeys {
    private static let signature: OSType = 0x534B544D
    private static let codes = [kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9,
                                kVK_F10, kVK_F11, kVK_F12]
    private var handler: EventHandlerRef?
    private var registrations: [EventHotKeyRef] = []
    private var action: ((Int) -> Void)?

    func enable(extendedKeys: Set<Int>, action: @escaping (Int) -> Void) -> Int? {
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
        guard status == noErr else { return 0 }

        for number in Array(1...9) + extendedKeys.sorted() {
            let code = Self.codes[number - 1]
            var registration: EventHotKeyRef?
            let key = EventHotKeyID(signature: Self.signature, id: UInt32(number))
            guard RegisterEventHotKey(UInt32(code), 0, key, target, UInt32(kEventHotKeyExclusive), &registration) == noErr,
                  let registration else {
                disable()
                return number
            }
            registrations.append(registration)
        }
        return nil
    }

    func disable() {
        registrations.forEach { UnregisterEventHotKey($0) }
        registrations.removeAll()
        if let handler { RemoveEventHandler(handler) }
        handler = nil
        action = nil
    }
}
