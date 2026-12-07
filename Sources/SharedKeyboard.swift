import AppKit
import CoreGraphics

@MainActor
final class SharedKeyboard {
    struct Game {
        let name: String
        private let url: URL?
        private let bundle: String?
        private let pid: pid_t

        init?(_ app: NSRunningApplication?) {
            guard let app, app.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return nil }
            name = app.localizedName ?? app.bundleIdentifier ?? "遊戲"
            url = app.bundleURL?.standardizedFileURL
            bundle = app.bundleIdentifier
            pid = app.processIdentifier
        }

        func matches(_ app: NSRunningApplication?) -> Bool {
            guard let app else { return false }
            if let url { return app.bundleURL?.standardizedFileURL == url }
            if let bundle { return app.bundleIdentifier == bundle }
            return app.processIdentifier == pid
        }
    }

    enum Status { case active, permissionRequired, unavailable }

    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var keys: Set<Int> = []
    private var pressed: Set<Int> = []
    private var game: Game?
    private var action: ((Int) -> Void)?
    private var onDisabled: (() -> Void)?

    func start(game: Game, keys: Set<Int>, action: @escaping (Int) -> Void,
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
              game?.matches(NSWorkspace.shared.frontmostApplication) == true else { return }
        // Run the timer action outside the event-tap callback.
        DispatchQueue.main.async { [weak self] in
            guard let self, self.keys.contains(key),
                  self.game?.matches(NSWorkspace.shared.frontmostApplication) == true else { return }
            self.action?(key)
        }
    }
}
