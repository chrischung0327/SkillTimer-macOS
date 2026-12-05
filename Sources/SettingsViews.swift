import SwiftUI

struct ProfileEditor: View {
    @ObservedObject var session: Session
    @State var draft: Profile
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Edit profile").font(.system(size: 22, weight: .semibold))
            TextField("Profile name", text: $draft.name)
            ScrollView {
                VStack(spacing: 9) {
                    ForEach($draft.skills) { $skill in
                        VStack(spacing: 6) {
                            HStack {
                                TextField("Skill name", text: $skill.name).frame(minWidth: 140)
                                Picker("Mode", selection: $skill.mode) {
                                    ForEach(TimerMode.allCases) { Text($0.title).tag($0) }
                                }.labelsHidden().frame(width: 115)
                                Picker("Shortcut", selection: $skill.key) {
                                    ForEach(1...6, id: \.self) { Text("F\($0)").tag($0) }
                                }.labelsHidden().frame(width: 70)
                                Button(role: .destructive) { draft.skills.removeAll { $0.id == skill.id } } label: {
                                    Image(systemName: "minus.circle").accessibilityLabel("Remove \(skill.name)")
                                }.buttonStyle(.plain).disabled(draft.skills.count == 1)
                            }
                            HStack(spacing: 10) {
                                Text("Seconds")
                                TextField("Seconds", value: $skill.seconds, format: .number).frame(width: 57)
                                if skill.mode == .alternate {
                                    Text("Phase 2")
                                    TextField("Phase 2", value: $skill.secondPhase, format: .number).frame(width: 57)
                                }
                                Spacer()
                                Toggle("Count up", isOn: $skill.countUp).toggleStyle(.checkbox)
                                Toggle("Voice", isOn: $skill.speaks).toggleStyle(.checkbox)
                            }.font(.system(size: 11)).foregroundStyle(Theme.muted)
                        }
                        .padding(9).background(Theme.card, in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
            HStack {
                Button("Add timer") {
                    let active = Set(draft.skills.map(\.key))
                    if let next = (1...6).first(where: { !active.contains($0) }) {
                        draft.skills.append(Skill(name: "New skill", seconds: 60, key: next))
                    }
                }.buttonStyle(CommandButton()).disabled(draft.skills.count >= 6)
                if session.preferences.profiles.count > 1 {
                    Button("Delete profile", role: .destructive) { confirmDelete = true }
                }
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                Button("Save") { session.apply(draft); dismiss() }
                    .buttonStyle(CommandButton(prominent: true)).disabled(!Storage.valid(draft))
            }
        }
        .padding(22).frame(width: 550, height: 530)
        .background(Theme.surface).foregroundStyle(Theme.text)
        .confirmationDialog("Delete \(draft.name)?", isPresented: $confirmDelete) {
            Button("Delete profile", role: .destructive) { session.deleteProfile(); dismiss() }
        }
    }
}

struct OverlaySettings: View {
    @ObservedObject var session: Session
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Overlay settings").font(.system(size: 22, weight: .semibold))
            Toggle("Compact size", isOn: Binding(get: { session.preferences.compact }, set: session.setCompact))
                .toggleStyle(.checkbox)
            Text("Nudge position").font(.system(size: 12, weight: .semibold))
            HStack {
                nudge("arrow.left", x: -1, y: 0)
                nudge("arrow.up", x: 0, y: -1)
                nudge("arrow.down", x: 0, y: 1)
                nudge("arrow.right", x: 1, y: 0)
                Button("Reset position") { session.overlayReset?() }.buttonStyle(CommandButton())
            }
            HStack {
                Button(session.overlayVisible ? "Hide overlay" : "Show overlay") { session.toggleOverlay() }
                Spacer()
                Button("Done") { dismiss() }.buttonStyle(CommandButton(prominent: true))
            }
        }.padding(22).frame(width: 360)
            .background(Theme.surface).foregroundStyle(Theme.text)
    }

    private func nudge(_ icon: String, x: Int, y: Int) -> some View {
        Button { session.overlayMove?(x, y) } label: { Image(systemName: icon).accessibilityLabel(icon) }
            .buttonStyle(CommandButton())
    }
}
