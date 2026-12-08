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
                            Text("技能倒數").font(.system(size: 20, weight: .semibold))
                            Spacer()
                            Button { editing = true } label: { Label("編輯設定檔", systemImage: "slider.horizontal.3") }
                                .buttonStyle(CommandButton())
                        }
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                            ForEach(session.profile.skillsByShortcut) { skill in
                                let index = session.profile.skills.firstIndex { $0.id == skill.id } ?? 0
                                SkillCard(skill: skill, reading: session.reading(skill), paused: session.paused,
                                          color: Theme.skillColor(at: index)) {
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
        .alert("技能計時器", isPresented: Binding(
            get: { session.notice != nil }, set: { if !$0 { session.notice = nil } }
        )) { Button("好", role: .cancel) {} } message: { Text(session.notice ?? "") }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: "timer")
                .font(.system(size: 23, weight: .semibold)).foregroundStyle(Theme.accent)
                .frame(width: 47, height: 47)
                .background(Theme.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 13))
            VStack(alignment: .leading, spacing: 3) {
                Text("技能計時器").font(.system(size: 28, weight: .bold, design: .rounded))
                Picker("設定檔", selection: Binding(get: { session.preferences.selected }, set: session.select)) {
                    ForEach(session.preferences.profiles) { Text($0.name).tag($0.id) }
                }.labelsHidden().frame(width: 145, alignment: .leading)
            }
            Spacer()
            Menu {
                Button("新增設定檔") { session.newProfile(); editing = true }
                Button("匯入 JSON⋯") { session.importProfile() }
                Button("匯出 JSON⋯") { session.exportProfile() }
            } label: {
                Label("設定檔", systemImage: "folder")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            Button {
                session.toggleOverlay()
            } label: {
                Label(session.overlayVisible ? "隱藏浮動視窗" : "顯示浮動視窗",
                      systemImage: session.overlayVisible ? "rectangle.slash" : "rectangle.on.rectangle")
            }.buttonStyle(CommandButton(prominent: true))
        }
        .padding(.horizontal, 24).padding(.vertical, 17)
        .background(Theme.surface)
    }

    private var keyStatus: String {
        if let count = session.gameSelectionCountdown { return "請切到遊戲視窗 · \(count) 秒" }
        if session.shortcutMode == .shared {
            if session.sharedGame == nil { return "共用按鍵尚未選擇遊戲" }
            return session.liveKeys ? "共用按鍵已啟用" : "共用按鍵已停用"
        }
        guard session.liveKeys else { return "遊戲快捷鍵未啟用" }
        return session.unavailableKeys.isEmpty ? "遊戲快捷鍵已啟用" : "部分遊戲快捷鍵已啟用"
    }

    private var keyButtonTitle: String {
        if session.shortcutMode == .shared {
            if session.sharedGame == nil { return "共用按鍵：選擇遊戲" }
            return session.liveKeys ? "停用共用按鍵" : "啟用共用按鍵"
        }
        return session.liveKeys ? "停用專用快捷鍵" : "啟用專用快捷鍵"
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(spacing: 7) {
                Circle().fill(session.liveKeys ? Theme.accent : Theme.muted).frame(width: 6, height: 6)
                Text(keyStatus).font(.system(size: 13, weight: .semibold))
            }
            Button(keyButtonTitle) {
                session.setKeys(!session.liveKeys)
            }.buttonStyle(CommandButton())
                .disabled(session.gameSelectionCountdown != nil)
            Menu {
                Button("共用按鍵：選擇遊戲") { session.chooseSharedGame() }
                Button("專用快捷鍵（會占用按鍵）") { session.useExclusiveKeys() }.disabled(session.shortcutMode == .exclusive)
            } label: {
                Label("快捷鍵模式", systemImage: "keyboard")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .disabled(session.gameSelectionCountdown != nil)
            if session.shortcutMode == .shared {
                Text(session.sharedGame.map { "遊戲：\($0.name)" } ?? "遊戲與計時器可使用同一顆按鍵。")
                    .font(.system(size: 11)).foregroundStyle(Theme.muted)
            } else if session.unavailableKeys.isEmpty {
                Text("啟用期間，本程式會使用目前設定檔的技能鍵、F10 和 F11。")
                    .font(.system(size: 11)).foregroundStyle(Theme.muted)
            } else {
                let unavailable = session.unavailableKeys.map(session.shortcutTitle(for:)).joined(separator: "、")
                Text("無法使用：\(unavailable)")
                    .font(.system(size: 11)).foregroundStyle(Theme.amber)

            }
            Divider().overlay(Theme.line)
            Button { session.togglePause() } label: {
                HStack {
                    Label(session.paused ? "繼續" : "暫停", systemImage: session.paused ? "play" : "pause")
                    Spacer()
                    KeyTag(title: "F10")
                }
            }.buttonStyle(.plain)
            Button { session.toggleOverlay() } label: {
                HStack {
                    Label("切換浮動視窗", systemImage: "rectangle.on.rectangle")
                    Spacer()
                }
            }.buttonStyle(.plain)
            Button { session.resetAll() } label: {
                HStack {
                    Label("重設全部", systemImage: "arrow.counterclockwise")
                    Spacer()
                    if !session.unavailableKeys.contains(ShortcutKey.reset) {
                        KeyTag(title: "F11")
                    } else if !session.unavailableKeys.contains(ShortcutKey.resetFallback) {
                        KeyTag(title: "F12")
                    }
                }
            }.buttonStyle(.plain)
            Divider().overlay(Theme.line)
            Toggle("提前 5 秒語音提醒", isOn: Binding(get: { session.preferences.voice }, set: session.setVoice))
                .toggleStyle(.checkbox)
            Button { session.previewVoice() } label: { Label("試聽語音", systemImage: "speaker.wave.2") }
                .buttonStyle(CommandButton())
            Button { placement = true } label: { Label("浮動視窗設定", systemImage: "arrow.up.left.and.arrow.down.right") }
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
    let color: Color
    let start: () -> Void
    let stop: () -> Void

    private var urgent: Bool { reading.approaching }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(skill.name).font(.system(size: 16, weight: .semibold)).lineLimit(1)
                    .foregroundStyle(color)
                Spacer(minLength: 4)
                KeyTag(title: skill.shortcutTitle)
            }
            Text(timeString(reading.seconds))
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .monospacedDigit().foregroundStyle(urgent ? Theme.urgency : Theme.text)
            GeometryReader { bounds in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.line)
                    Capsule().fill(urgent ? Theme.urgency : Theme.muted)
                        .frame(width: bounds.size.width * reading.fraction)
                }
            }
            .frame(height: 3)
            .animation(.easeOut(duration: 0.24), value: reading.seconds)
            HStack(spacing: 5) {
                Text(reading.completed ? "已結束" : reading.running ? (paused ? "已暫停" : "計時中") : skill.mode.title)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
                Spacer(minLength: 2)
                if reading.running {
                    Button(action: stop) { Image(systemName: "stop.fill") }
                        .buttonStyle(.plain).help("停止「\(skill.name)」").accessibilityLabel("停止「\(skill.name)」")
                        .padding(.trailing, 4)
                }
                Button(action: start) { Image(systemName: reading.running ? "arrow.clockwise" : "play.fill") }
                    .buttonStyle(.plain).disabled(paused)
                    .accessibilityLabel("開始「\(skill.name)」")
                    .help(reading.running ? "重新開始「\(skill.name)」" : "開始「\(skill.name)」")
                    .foregroundStyle(color)
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(urgent ? Theme.urgency.opacity(0.9) : Theme.line) }
    }
}
