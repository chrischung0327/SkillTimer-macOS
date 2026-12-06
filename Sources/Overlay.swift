import AppKit
import SwiftUI

final class DragHandle: NSView {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
    override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
    override func accessibilityLabel() -> String? { "移動浮動視窗" }
}

struct DragControl: NSViewRepresentable {
    func makeNSView(context: Context) -> DragHandle { DragHandle() }
    func updateNSView(_ view: DragHandle, context: Context) {}
}

struct OverlayContent: View {
    @ObservedObject var session: Session

    var body: some View {
        let compact = session.preferences.compact
        HStack(spacing: 0) {
            Image(systemName: "line.3.horizontal")
                .font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.muted)
                .frame(width: 25)
                .frame(maxHeight: .infinity)
                .overlay(DragControl())
            ForEach(session.profile.skillsByShortcut) { skill in
                let reading = session.reading(skill)
                let color = Theme.skillColor(at: session.profile.skills.firstIndex { $0.id == skill.id } ?? 0)
                let urgent = reading.approaching
                VStack(spacing: 2) {
                    Text(skill.name).font(.system(size: compact ? 10 : 12, weight: .medium)).lineLimit(1)
                        .foregroundStyle(color)
                    Text(timeString(reading.seconds)).font(.system(size: compact ? 16 : 21, weight: .bold, design: .rounded))
                        .monospacedDigit().foregroundStyle(urgent ? Theme.urgency : Theme.text)
                }
                .frame(width: compact ? 47 : 62)
                .padding(.vertical, compact ? 5 : 8)
                .overlay(alignment: .leading) { Rectangle().fill(Theme.line).frame(width: 1).padding(.vertical, 6) }
                .overlay {
                    if urgent {
                        RoundedRectangle(cornerRadius: 6).strokeBorder(Theme.urgency, lineWidth: 1)
                            .padding(2).allowsHitTesting(false)
                    }
                }
            }
        }
        .background(Theme.surface.opacity(0.96), in: RoundedRectangle(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.line) }
        .fixedSize()
        .environment(\.colorScheme, .dark)
    }
}

@MainActor
final class OverlayPanel: NSObject, NSWindowDelegate {
    private let panel: NSPanel
    private let host: NSHostingView<OverlayContent>
    private unowned let session: Session
    private var moving = false

    init(session: Session) {
        self.session = session
        host = NSHostingView(rootView: OverlayContent(session: session))
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 320, height: 43),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        super.init()
        panel.contentView = host
        panel.delegate = self
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .statusBar
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.isReleasedWhenClosed = false
    }

    func setVisible(_ visible: Bool) {
        if visible {
            resize()
            if let point = session.preferences.overlayPosition {
                place(x: point.x, y: primaryTop - point.y)
            } else {
                reset()
            }
            panel.orderFrontRegardless()
        } else {
            panel.orderOut(nil)
        }
    }

    func resize() {
        host.layoutSubtreeIfNeeded()
        let fitting = host.fittingSize
        let current = panel.frame
        guard fitting.width > 0, fitting.height > 0, current.size != fitting else { return }
        moving = true
        panel.setContentSize(fitting)
        panel.setFrameTopLeftPoint(NSPoint(x: current.minX, y: current.maxY))
        moving = false
    }

    func nudge(x: Int, y: Int) {
        if !panel.isVisible { session.toggleOverlay() }
        place(x: panel.frame.minX + CGFloat(x), y: panel.frame.maxY - CGFloat(y))
    }

    func reset() {
        guard let screen = panel.screen ?? NSScreen.main ?? NSScreen.screens.first else { return }
        let area = screen.visibleFrame
        place(x: area.minX + 20, y: area.maxY - 18)
    }

    func windowDidMove(_ notification: Notification) {
        if !moving, panel.isVisible { savePosition() }
    }

    private var primaryTop: CGFloat { NSScreen.screens.first?.frame.maxY ?? 0 }

    private func place(x: CGFloat, y: CGFloat) {
        let options = NSScreen.screens.map { screen in
            let frame = screen.visibleFrame
            return NSPoint(x: max(frame.minX, min(x, frame.maxX - panel.frame.width)),
                           y: min(frame.maxY, max(y, frame.minY + panel.frame.height)))
        }
        guard let point = options.min(by: {
            hypot($0.x - x, $0.y - y) < hypot($1.x - x, $1.y - y)
        }) else { return }
        moving = true
        panel.setFrameTopLeftPoint(point)
        moving = false
        savePosition()
    }

    private func savePosition() {
        session.rememberOverlay(OverlayPosition(x: panel.frame.minX, y: primaryTop - panel.frame.maxY))
    }
}
