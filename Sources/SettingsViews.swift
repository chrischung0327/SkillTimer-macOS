import AppKit
import SwiftUI

struct ProfileEditor: View {
    @ObservedObject var session: Session
    @State var draft: Profile
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false
    @State private var recordingSkill: UUID?
    @State private var keyMonitor: Any?
    @State private var shortcutNotice: String?
    @State private var pendingShift: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("編輯設定檔").font(.system(size: 22, weight: .semibold))
            TextField("設定檔名稱", text: $draft.name)
            Text(shortcutNotice ?? "點選技能旁的按鍵，再按一下鍵盤。若該鍵已分配給另一個技能，兩個技能會交換快捷鍵。")
                .font(.system(size: 11)).foregroundStyle(Theme.muted)
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(spacing: 9) {
                        ForEach($draft.skills) { $skill in
                            let id = skill.id
                            VStack(spacing: 6) {
                                HStack {
                                    TextField("技能名稱", text: $skill.name).frame(minWidth: 140)
                                    Picker("計時模式", selection: $skill.mode) {
                                        ForEach(TimerMode.allCases) { Text($0.title).tag($0) }
                                    }.labelsHidden().frame(width: 115)
                                    Button(recordingSkill == id ? "按一下鍵盤…" : skill.shortcutTitle) {
                                        shortcutNotice = nil
                                        pendingShift = nil
                                        recordingSkill = recordingSkill == id ? nil : id
                                    }
                                    .buttonStyle(CommandButton())
                                    .frame(minWidth: 84)
                                    .accessibilityLabel("「\(skill.name)」的快捷鍵，\(skill.shortcutTitle)")
                                    Button(role: .destructive) { draft.skills.removeAll { $0.id == skill.id } } label: {
                                        Image(systemName: "minus.circle").accessibilityLabel("移除「\(skill.name)」")
                                    }.buttonStyle(.plain).disabled(draft.skills.count == 1)
                                }
                                HStack(spacing: 10) {
                                    Text("秒數")
                                    TextField("秒數", value: $skill.seconds, format: .number).frame(width: 57)
                                    if skill.mode == .alternate {
                                        Text("第二階段")
                                        TextField("第二階段", value: $skill.secondPhase, format: .number).frame(width: 57)
                                    }
                                    Spacer()
                                    Toggle("正向計時", isOn: $skill.countUp).toggleStyle(.checkbox)
                                    Toggle("語音提醒", isOn: $skill.speaks).toggleStyle(.checkbox)
                                }.font(.system(size: 11)).foregroundStyle(Theme.muted)
                            }
                            .padding(9).background(Theme.card, in: RoundedRectangle(cornerRadius: 8))
                            .id(skill.id)
                        }
                    }
                }
                .onChange(of: draft.skills.count) { oldCount, newCount in
                    if newCount > oldCount, let added = draft.skills.last {
                        scroll.scrollTo(added.id, anchor: .bottom)
                    }
                }
            }
            HStack {
                Button("新增計時器") {
                    if let next = draft.nextSkillKey {
                        draft.skills.append(Skill(name: "新技能", seconds: 60, key: next))
                    }
                }.buttonStyle(CommandButton()).disabled(draft.nextSkillKey == nil)
                if session.preferences.profiles.count > 1 {
                    Button("刪除設定檔", role: .destructive) { confirmDelete = true }
                }
                Spacer()
                Button("取消", role: .cancel) { dismiss() }
                Button("儲存") { session.apply(draft); dismiss() }
                    .buttonStyle(CommandButton(prominent: true)).disabled(!Storage.valid(draft))
            }
        }
        .padding(22).frame(width: 550, height: 530)
        .background(Theme.surface).foregroundStyle(Theme.text)
        .onAppear {
            session.setEditingProfile(true)
            keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { event in
                guard let id = recordingSkill else { return event }
                recordShortcut(event, for: id)
                return nil
            }
        }
        .onDisappear {
            if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
            session.setEditingProfile(false)
        }
        .confirmationDialog("要刪除「\(draft.name)」嗎？", isPresented: $confirmDelete) {
            Button("刪除設定檔", role: .destructive) { session.deleteProfile(); dismiss() }
        }
    }
    private func recordShortcut(_ event: NSEvent, for id: UUID) {
        let code = Int(event.keyCode)
        let key: Int?
        if event.type == .flagsChanged {
            if let down = ShortcutKey.shiftIsDown(code: code, flags: UInt64(event.modifierFlags.rawValue)) {
                if down {
                    let otherModifiers: NSEvent.ModifierFlags = [.command, .option, .control]
                    pendingShift = event.modifierFlags.intersection(otherModifiers).isEmpty ? code : nil
                    return
                }
                guard pendingShift == code else { return }
                pendingShift = nil
                key = ShortcutKey.identifier(for: code)
            } else {
                pendingShift = nil
                return
            }
        } else {
            pendingShift = nil
            guard !event.isARepeat else { return }
            key = ShortcutKey.identifier(for: event)
        }
        guard let key else {
            shortcutNotice = "請按一個按鍵。快捷鍵不能使用組合鍵。"
            return
        }
        guard draft.assignShortcut(key, label: ShortcutKey.label(for: event), to: id) else {
            shortcutNotice = "F10 用於暫停，F11 與備用的 F12 用於重設。請選其他按鍵。"
            return
        }
        recordingSkill = nil
        shortcutNotice = ShortcutKey.isShift(code) ? "Shift 需使用共用按鍵模式。" : nil
    }
}

struct OverlaySettings: View {
    @ObservedObject var session: Session
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("浮動視窗設定").font(.system(size: 22, weight: .semibold))
            percentSlider("視窗大小", value: session.preferences.overlaySize,
                          range: Preferences.overlaySizeRange, set: session.setOverlaySize)
            percentSlider("背景透明度", value: session.preferences.overlayTransparency,
                          range: Preferences.overlayTransparencyRange, set: session.setOverlayTransparency)
            Text("透明度越高，越容易看見視窗後方。技能名稱與秒數會保持清楚。")
                .font(.system(size: 11)).foregroundStyle(Theme.muted)
            Text("微調位置").font(.system(size: 12, weight: .semibold))
            HStack {
                nudge("arrow.left", label: "向左微調", x: -1, y: 0)
                nudge("arrow.up", label: "向上微調", x: 0, y: -1)
                nudge("arrow.down", label: "向下微調", x: 0, y: 1)
                nudge("arrow.right", label: "向右微調", x: 1, y: 0)
                Button("重設位置") { session.overlayReset?() }.buttonStyle(CommandButton())
            }
            HStack {
                Button(session.overlayVisible ? "隱藏浮動視窗" : "顯示浮動視窗") { session.toggleOverlay() }
                Spacer()
                Button("完成") { dismiss() }.buttonStyle(CommandButton(prominent: true))
            }
        }.padding(22).frame(width: 360)
            .background(Theme.surface).foregroundStyle(Theme.text)
            .onDisappear { session.saveOverlayAppearance() }
    }

    private func percentSlider(_ label: String, value: Int, range: ClosedRange<Int>,
                               set: @escaping (Int) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                Spacer()
                Text("\(value)%").monospacedDigit()
            }
            Slider(value: Binding(get: { Double(value) }, set: { set(Int($0)) }),
                   in: Double(range.lowerBound)...Double(range.upperBound), step: 5) {
                Text(label)
            }.labelsHidden().accessibilityLabel(label)
        }
    }

    private func nudge(_ icon: String, label: String, x: Int, y: Int) -> some View {
        Button { session.overlayMove?(x, y) } label: { Image(systemName: icon).accessibilityLabel(label) }
            .buttonStyle(CommandButton())
    }
}
