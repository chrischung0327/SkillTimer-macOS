import AppKit
import Combine

@MainActor
final class Session: ObservableObject {
    @Published private(set) var preferences: Preferences
    @Published private(set) var readings: [UUID: TimerReading] = [:]
    @Published private(set) var liveKeys = false
    @Published private(set) var unavailableKeys: [Int] = []
    @Published private(set) var gameSelectionCountdown: Int?
    @Published private(set) var overlayVisible = false
    @Published private(set) var paused = false
    @Published var notice: String?

    var overlayChanged: ((Bool) -> Void)?
    var overlayMove: ((Int, Int) -> Void)?
    var overlayReset: (() -> Void)?

    var profile: Profile { preferences.profiles.first { $0.id == preferences.selected } ?? preferences.profiles[0] }
    var shortcutMode: ShortcutMode { preferences.effectiveShortcutMode }
    var sharedGame: SharedGame? { preferences.sharedGame }
    private var editingProfile = false
    private var timers = TimerCore()
    private var timer: Timer?
    private let keys = GlobalKeys()
    private let sharedKeyboard = SharedKeyboard()
    private var chooseGameTask: Task<Void, Never>?
    private let alerts = VoiceAlerts()
    private let clock = { ProcessInfo.processInfo.systemUptime }
    private var pauseStart: TimeInterval?
    private var pausedDuration: TimeInterval = 0

    init() { preferences = Storage.load() }

    func begin() {
        update()
        refreshKeys()
        let timer = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.update() }
        }
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    func finish() {
        timer?.invalidate()
        chooseGameTask?.cancel()
        sharedKeyboard.stop()
        keys.disable()
        alerts.stop()
        save()
    }

    func reading(_ skill: Skill) -> TimerReading {
        readings[skill.id] ?? timers.reading(skill, at: elapsedTime)
    }

    private var elapsedTime: TimeInterval { (pauseStart ?? clock()) - pausedDuration }

    private func update() {
        let time = elapsedTime
        if !paused, preferences.voice {
            alerts.tick(warnings: timers.tick(profile.skills, at: time), at: time)
        }
        let next = Dictionary(uniqueKeysWithValues: profile.skills.map { ($0.id, timers.reading($0, at: time)) })
        if next != readings { readings = next }
    }

    func start(_ skill: Skill) {
        guard !paused else { return }
        alerts.cancel(skill.id)
        timers.start(skill, at: elapsedTime)
        update()
    }

    func stop(_ skill: Skill) {
        alerts.cancel(skill.id)
        timers.stop(skill.id)
        update()
    }

    func resetAll() {
        resetTimers()
        if shortcutMode == .exclusive, preferences.shortcutsRequested, !editingProfile, !unavailableKeys.isEmpty {
            updateKeyStatus(keys.retryUnavailable())
        }
    }

    private func resetTimers() {
        timers.reset()
        pauseStart = nil
        pausedDuration = 0
        paused = false
        alerts.stop()
        update()
    }

    func togglePause() {
        if let since = pauseStart {
            pausedDuration += clock() - since
            pauseStart = nil
        } else {
            pauseStart = clock()
            alerts.stop()
        }
        paused.toggle()
        update()
    }

    func setKeys(_ enabled: Bool) {
        if enabled, shortcutMode == .shared, sharedGame == nil {
            chooseSharedGame()
            return
        }
        preferences.shortcutMode = shortcutMode
        preferences.globalKeys = enabled
        refreshKeys()
        save()
    }

    func chooseSharedGame() {
        guard gameSelectionCountdown == nil else { return }
        if shortcutMode == .exclusive {
            preferences.shortcutMode = .shared
            preferences.globalKeys = false
            refreshKeys()
            save()
        }
        guard CGPreflightListenEventAccess() || CGRequestListenEventAccess() else {
            showInputMonitoringNotice()
            return
        }
        gameSelectionCountdown = 5
        refreshKeys()
        chooseGameTask = Task { [weak self] in
            for remaining in stride(from: 4, through: 0, by: -1) {
                do { try await Task.sleep(for: .seconds(1)) }
                catch { return }
                guard let self else { return }
                if remaining > 0 { self.gameSelectionCountdown = remaining }
                else { self.finishChoosingGame() }
            }
        }
    }

    private func finishChoosingGame() {
        gameSelectionCountdown = nil
        chooseGameTask = nil
        guard let game = SharedGame.foreground() else {
            refreshKeys()
            notice = "找不到前景遊戲視窗。請重新選擇。"
            return
        }
        preferences.sharedGame = game
        preferences.shortcutMode = .shared
        preferences.globalKeys = true
        refreshKeys()
        save()
    }

    func useExclusiveKeys() {
        guard gameSelectionCountdown == nil, shortcutMode != .exclusive else { return }
        preferences.shortcutMode = .exclusive
        preferences.globalKeys = false
        refreshKeys()
        save()
    }

    private func showInputMonitoringNotice() {
        notice = "請在「系統設定 → 隱私權與安全性 → 輸入監控」允許技能計時器，重新開啟程式後再選擇遊戲。"
    }

    func setEditingProfile(_ editing: Bool) {
        guard editingProfile != editing else { return }
        editingProfile = editing
        refreshKeys()
    }

    private func refreshKeys() {
        unavailableKeys = []
        sharedKeyboard.stop()
        guard !editingProfile, gameSelectionCountdown == nil else {
            keys.disable()
            liveKeys = false
            return
        }
        if shortcutMode == .shared {
            keys.disable()
            liveKeys = false
            guard preferences.shortcutsRequested, let game = sharedGame else { return }
            let gameKeys = Set(profile.skills.map(\.key) + [ShortcutKey.pause, ShortcutKey.reset])
            switch sharedKeyboard.start(game: game, keys: gameKeys, action: { [weak self] in self?.handleKey($0) },
                                        onDisabled: { [weak self] in
                                            self?.liveKeys = false
                                            self?.showInputMonitoringNotice()
                                        }) {
            case .active: liveKeys = true
            case .permissionRequired: showInputMonitoringNotice()
            case .unavailable: notice = "macOS 無法啟用共用按鍵。"
            }
            return
        }
        guard preferences.shortcutsRequested else {
            keys.disable()
            liveKeys = false
            return
        }
        guard let result = keys.enable(skillKeys: profile.skills.map(\.key), action: { [weak self] key in
            guard let self, self.liveKeys, !self.unavailableKeys.contains(key) else { return }
            self.handleKey(key)
        }) else {
            liveKeys = false
            notice = "macOS 無法註冊快捷鍵。"
            return
        }
        updateKeyStatus(result)
    }

    private func updateKeyStatus(_ result: (active: Set<Int>, unavailable: [Int])) {
        unavailableKeys = result.unavailable
        liveKeys = !result.active.isEmpty
    }

    func shortcutTitle(for key: Int) -> String {
        profile.skills.first { $0.key == key }?.shortcutTitle ?? ShortcutKey.title(for: key)
    }

    func handleKey(_ key: Int) {
        switch key {
        case ShortcutKey.pause: togglePause()
        case ShortcutKey.reset, ShortcutKey.resetFallback: resetAll()
        default:
            if let skill = profile.skills.first(where: { $0.key == key }) { start(skill) }
        }
    }

    func toggleOverlay() {
        overlayVisible.toggle()
        overlayChanged?(overlayVisible)
    }

    func setVoice(_ enabled: Bool) {
        preferences.voice = enabled
        if !enabled { alerts.stop() }
        save()
    }

    func previewVoice() {
        if let first = profile.skills.first { alerts.preview(first.name) }
    }

    func setOverlaySize(_ percent: Int) { preferences.overlaySizePercent = percent }

    func setOverlayTransparency(_ percent: Int) { preferences.overlayTransparencyPercent = percent }

    func saveOverlayAppearance() { save() }

    func rememberOverlay(_ position: OverlayPosition) {
        guard preferences.overlayPosition != position else { return }
        preferences.overlayPosition = position
        save()
    }

    func select(_ id: UUID) {
        guard preferences.profiles.contains(where: { $0.id == id }) else { return }
        preferences.selected = id
        refreshKeys()
        resetTimers()
        save()
    }

    func newProfile() {
        let profile = Profile(name: "新設定檔", skills: [Skill(name: "新技能", seconds: 60, key: 1)])
        preferences.profiles.append(profile)
        select(profile.id)
    }

    func apply(_ profile: Profile) {
        guard Storage.valid(profile), let index = preferences.profiles.firstIndex(where: { $0.id == profile.id }) else {
            notice = "請輸入名稱和有效的秒數，並為每個計時器設定不同的快捷鍵。"
            return
        }
        preferences.profiles[index] = profile
        refreshKeys()
        resetTimers()
        save()
    }

    func deleteProfile() {
        guard preferences.profiles.count > 1 else { return }
        preferences.profiles.removeAll { $0.id == preferences.selected }
        select(preferences.profiles[0].id)
    }

    func importProfile() {
        let picker = NSOpenPanel()
        picker.title = "匯入設定檔"
        picker.prompt = "匯入"
        picker.allowedContentTypes = [.json]
        guard picker.runModal() == .OK, let url = picker.url else { return }
        do {
            let newProfile = try Storage.readProfile(Data(contentsOf: url))
            preferences.profiles.append(newProfile)
            select(newProfile.id)
        } catch { notice = "無法將這個檔案匯入為技能計時器的設定檔。" }
    }

    func exportProfile() {
        let picker = NSSavePanel()
        picker.title = "匯出設定檔"
        picker.prompt = "匯出"
        picker.allowedContentTypes = [.json]
        picker.nameFieldStringValue = profile.name + ".json"
        guard picker.runModal() == .OK, let url = picker.url else { return }
        do { try JSONEncoder().encode(profile).write(to: url, options: .atomic) }
        catch { notice = "無法匯出設定檔。" }
    }

    private func save() {
        do { try Storage.save(preferences) }
        catch { notice = "無法儲存設定。" }
    }
}
