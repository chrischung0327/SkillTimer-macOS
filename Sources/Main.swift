import AppKit
import Combine
import SwiftUI

@main
struct SkillTimerApp {
    @MainActor static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        app.run()
        withExtendedLifetime(delegate) {}
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let session = Session()
    private var window: NSWindow?
    private var overlay: OverlayPanel?
    private var menuBar: NSStatusItem?
    private var observation: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let dashboard = Dashboard(session: session)
        let controller = NSHostingController(rootView: dashboard)
        let window = NSWindow(contentViewController: controller)
        window.title = "Skill Timer"
        window.setContentSize(NSSize(width: 930, height: 560))
        window.contentMinSize = NSSize(width: 820, height: 515)
        window.titlebarAppearsTransparent = true
        window.backgroundColor = NSColor(Theme.surface)
        window.appearance = NSAppearance(named: .darkAqua)
        window.isReleasedWhenClosed = false
        window.center()
        self.window = window

        let overlay = OverlayPanel(session: session)
        self.overlay = overlay
        session.overlayChanged = { [weak overlay] in overlay?.setVisible($0) }
        session.overlayMove = { [weak overlay] x, y in overlay?.nudge(x: x, y: y) }
        session.overlayReset = { [weak overlay] in overlay?.reset() }
        observation = session.$preferences
            .map { "\($0.compact):\($0.selected):\($0.profiles.map { $0.skills.count })" }
            .removeDuplicates()
            .sink { [weak overlay] _ in DispatchQueue.main.async { overlay?.resize() } }

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "timer", accessibilityDescription: "Skill Timer")
        let menu = NSMenu()
        menu.addItem(makeItem("Open Skill Timer", action: #selector(openDashboard)))
        menu.addItem(makeItem("Toggle floating overlay", action: #selector(toggleOverlay)))
        menu.addItem(.separator())
        menu.addItem(makeItem("Quit Skill Timer", action: #selector(quit)))
        item.menu = menu
        menuBar = item
        NSApplication.shared.mainMenu = applicationMenu()
        session.begin()
        openDashboard()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openDashboard()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) { session.finish() }

    @objc private func openDashboard() {
        NSApplication.shared.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    @objc private func toggleOverlay() { session.toggleOverlay() }
    @objc private func quit() { NSApplication.shared.terminate(nil) }

    private func makeItem(_ title: String, action: Selector, shortcut: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: shortcut)
        item.target = self
        return item
    }

    private func applicationMenu() -> NSMenu {
        let bar = NSMenu()
        let app = NSMenuItem()
        let items = NSMenu()
        items.addItem(makeItem("Quit Skill Timer", action: #selector(quit), shortcut: "q"))
        app.submenu = items
        bar.addItem(app)
        let edit = NSMenuItem()
        let editing = NSMenu(title: "Edit")
        for (title, action, key) in [
            ("Cut", "cut:", "x"), ("Copy", "copy:", "c"), ("Paste", "paste:", "v"), ("Select All", "selectAll:", "a")
        ] { editing.addItem(withTitle: title, action: Selector(action), keyEquivalent: key) }
        edit.submenu = editing
        bar.addItem(edit)
        return bar
    }
}
