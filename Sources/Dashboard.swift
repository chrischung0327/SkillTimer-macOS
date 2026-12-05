import SwiftUI

struct Dashboard: View {
    @ObservedObject var session: Session
    @State private var editing = false
    @State private var placement = false

    var body: some View {
        VStack(spacing: 0) {
            header
            Rectangle().fill(Theme.line).frame(height: 1)
            HStack(alignment: .top, spacing: 24) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text("Skill timers").font(.system(size: 20, weight: .semibold))
                            Spacer()
                            Button { editing = true } label: { Label("Edit profile", systemImage: "slider.horizontal.3") }
                                .buttonStyle(CommandButton())
                        }
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                            ForEach(session.profile.skills) { skill in
                                SkillCard(skill: skill, reading: session.reading(skill), paused: session.paused) {
                                    session.start(skill)
                                } stop: {
                                    session.stop(skill)
                                }
                            }
                        }
                    }
                }
                sidebar
            }
            .padding(24)
            Spacer(minLength: 0)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.text)
        .environment(\.colorScheme, .dark)
        .sheet(isPresented: $editing) { ProfileEditor(session: session, draft: session.profile) }
        .sheet(isPresented: $placement) { OverlaySettings(session: session) }
        .alert("Skill Timer", isPresented: Binding(
            get: { session.notice != nil }, set: { if !$0 { session.notice = nil } }
        )) { Button("OK", role: .cancel) {} } message: { Text(session.notice ?? "") }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: "timer")
                .font(.system(size: 23, weight: .semibold)).foregroundStyle(Theme.accent)
                .frame(width: 47, height: 47)
                .background(Theme.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 13))
            VStack(alignment: .leading, spacing: 3) {
                Text("Skill Timer").font(.system(size: 28, weight: .bold, design: .rounded))
                Picker("Profile", selection: Binding(get: { session.preferences.selected }, set: session.select)) {
                    ForEach(session.preferences.profiles) { Text($0.name).tag($0.id) }
                }.labelsHidden().frame(width: 145, alignment: .leading)
            }
            Spacer()
            Menu {
                Button("New profile") { session.newProfile(); editing = true }
                Button("Import JSON…") { session.importProfile() }
                Button("Export JSON…") { session.exportProfile() }
            } label: {
                Label("Profiles", systemImage: "folder")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            Button {
                session.toggleOverlay()
            } label: {
                Label(session.overlayVisible ? "Hide overlay" : "Show overlay",
                      systemImage: session.overlayVisible ? "rectangle.slash" : "rectangle.on.rectangle")
            }.buttonStyle(CommandButton(prominent: true))
        }
        .padding(.horizontal, 24).padding(.vertical, 17)
        .background(Theme.surface)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(spacing: 7) {
                Circle().fill(session.liveKeys ? Theme.accent : Theme.muted).frame(width: 6, height: 6)
                Text(session.liveKeys ? "In-game keys active" : "In-game keys off").font(.system(size: 13, weight: .semibold))
            }
            Button(session.liveKeys ? "Release hotkeys" : "Enable in-game keys") {
                session.setKeys(!session.liveKeys)
            }.buttonStyle(CommandButton())
            Text("F1–F9 are reserved while enabled.")
                .font(.system(size: 11)).foregroundStyle(Theme.muted)
            Divider().overlay(Theme.line)
            Button { session.togglePause() } label: {
                HStack {
                    Label(session.paused ? "Resume" : "Pause", systemImage: session.paused ? "play" : "pause")
                    Spacer()
                    KeyTag(key: 7)
                }
            }.buttonStyle(.plain)
            Button { session.toggleOverlay() } label: {
                HStack {
                    Label("Toggle overlay", systemImage: "rectangle.on.rectangle")
                    Spacer()
                    KeyTag(key: 8)
                }
            }.buttonStyle(.plain)
            Button { session.reset() } label: {
                HStack {
                    Label("Reset all", systemImage: "arrow.counterclockwise")
                    Spacer()
                    KeyTag(key: 9)
                }
            }.buttonStyle(.plain)
            Divider().overlay(Theme.line)
            Toggle("Five-second voice alert", isOn: Binding(get: { session.preferences.voice }, set: session.setVoice))
                .toggleStyle(.checkbox)
            Button { session.previewVoice() } label: { Label("Preview voice", systemImage: "speaker.wave.2") }
                .buttonStyle(CommandButton())
            Button { placement = true } label: { Label("Overlay settings", systemImage: "arrow.up.left.and.arrow.down.right") }
                .buttonStyle(CommandButton())
        }
        .font(.system(size: 12))
        .padding(16)
        .frame(width: 217, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14))
        .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.line) }
        .padding(.top, 42)
    }
}

private struct SkillCard: View {
    let skill: Skill
    let reading: TimerReading
    let paused: Bool
    let start: () -> Void
    let stop: () -> Void

    private var color: Color { Theme.colors[skill.key - 1] }
    private var urgent: Bool { reading.running && reading.remaining <= 5 }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(skill.name).font(.system(size: 16, weight: .semibold)).lineLimit(1)
                Spacer(minLength: 4)
                KeyTag(key: skill.key)
            }
            Text(timeString(reading.seconds))
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .monospacedDigit().foregroundStyle(urgent ? Theme.amber : Theme.text)
            GeometryReader { bounds in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.line)
                    Capsule().fill(urgent ? Theme.amber : color)
                        .frame(width: bounds.size.width * reading.fraction)
                }
            }
            .frame(height: 3)
            .animation(.easeOut(duration: 0.24), value: reading.seconds)
            HStack(spacing: 5) {
                Text(reading.completed ? "Done" : reading.running ? (paused ? "Paused" : "Running") : skill.mode.title)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
                Spacer(minLength: 2)
                if reading.running {
                    Button(action: stop) { Image(systemName: "stop.fill") }
                        .buttonStyle(.plain).help("Stop \(skill.name)").accessibilityLabel("Stop \(skill.name)")
                        .padding(.trailing, 4)
                }
                Button(action: start) { Image(systemName: reading.running ? "arrow.clockwise" : "play.fill") }
                    .buttonStyle(.plain).disabled(paused)
                    .accessibilityLabel("Start \(skill.name)")
                    .help(reading.running ? "Restart \(skill.name)" : "Start \(skill.name)")
                    .foregroundStyle(color)
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(urgent ? Theme.amber.opacity(0.8) : Theme.line) }
    }
}
