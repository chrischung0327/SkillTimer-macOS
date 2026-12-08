import AppKit
import CoreGraphics

@MainActor
final class SharedKeyboard {
    enum Status { case active, permissionRequired, unavailable }

    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var keys: Set<Int> = []
    private var pressed: Set<Int> = []
    private var game: SharedGame?
    private var action: ((Int) -> Void)?
    private var onDisabled: (() -> Void)?

    func start(game: SharedGame, keys: Set<Int>, action: @escaping (Int) -> Void,
               onDisabled: @escaping () -> Void) -> Status {
        stop()
        guard CGPreflightListenEventAccess() || CGRequestListenEventAccess() else { return .permissionRequired }

        let events: [CGEventType] = [.keyDown, .keyUp, .flagsChanged]
        let mask = events.reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << $1.rawValue) }
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .listenOnly, eventsOfInterest: mask,
            callback: { _, type, event, info in
                if let info {
                    let keyboard = Unmanaged<SharedKeyboard>.fromOpaque(info).takeUnretainedValue()
                    MainActor.assumeIsolated { keyboard.handle(type, event) }
                }
                return Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ), let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0) else { return .unavailable }

        self.tap = tap
        self.source = source
        self.keys = keys
        self.game = game
        self.action = action
        self.onDisabled = onDisabled
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return .active
    }

    func stop() {
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        if let tap { CFMachPortInvalidate(tap) }
        source = nil
        tap = nil
        keys.removeAll()
        pressed.removeAll()
        game = nil
        action = nil
        onDisabled = nil
    }

    private func handle(_ type: CGEventType, _ event: CGEvent) {
        if type == .tapDisabledByTimeout {
            pressed.removeAll()
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return
        }
        if type == .tapDisabledByUserInput {
            let callback = onDisabled
            stop()
            callback?()
            return
        }
        let code = Int(event.getIntegerValueField(.keyboardEventKeycode))
        guard let key = ShortcutKey.identifier(for: code), keys.contains(key) else { return }
        let down: Bool
        switch type {
        case .keyUp: down = false
        case .keyDown:
            guard event.getIntegerValueField(.keyboardEventAutorepeat) == 0 else { return }
            down = true
        case .flagsChanged:
            guard let shift = ShortcutKey.shiftIsDown(code: code, flags: event.flags.rawValue) else { return }
            down = shift
        default: return
        }
        guard down else { pressed.remove(key); return }
        guard pressed.insert(key).inserted,
              game?.isForeground == true else { return }
        // Run the timer action outside the event-tap callback.
        DispatchQueue.main.async { [weak self] in
            guard let self, self.keys.contains(key),
                  self.game?.isForeground == true else { return }
            self.action?(key)
        }
    }
}

extension SharedGame {
    @MainActor static func foreground() -> SharedGame? {
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return nil }
        let url = (app.bundleURL ?? app.executableURL)?.standardizedFileURL
        guard url != nil || app.bundleIdentifier != nil else { return nil }
        return SharedGame(name: app.localizedName ?? app.bundleIdentifier ?? "遊戲", identityURL: url,
                          bundleIdentifier: app.bundleIdentifier)
    }

    @MainActor var isForeground: Bool {
        guard let app = NSWorkspace.shared.frontmostApplication else { return false }
        return matches(url: app.bundleURL ?? app.executableURL, bundle: app.bundleIdentifier)
    }
}
