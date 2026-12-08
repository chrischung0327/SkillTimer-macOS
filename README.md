# 技能計時器 · Skill Timer

打王時，把浮動視窗放在順手的位置，就能一邊打、一邊看技能倒數。按快捷鍵就能開始計時。技能快到時，會提前 5 秒用台灣華語提醒你。

覺得好用的話，歡迎在這個 GitHub 頁面右上角點一下 **⭐ Star**。

[English](#english)

## 下載與安裝

**[下載技能計時器（Apple 晶片 Mac）](https://github.com/chrischung0327/SkillTimer-macOS/releases/latest/download/SkillTimer-macOS-arm64.zip)** · [查看版本資訊](https://github.com/chrischung0327/SkillTimer-macOS/releases/latest)

適用於搭載 Apple 晶片（M 系列）的 Mac，需要 macOS 14 或更新版本。

1. 下載後，按兩下 ZIP 檔解壓縮。
2. 將解壓後的 `Skill Timer.app` 拖到「應用程式」，再按兩下打開。

### 第一次開啟時被 macOS 擋住

目前的下載版尚未經 Apple 公證。若你是從這個專案的 GitHub Releases 下載，且確認信任這份下載，可依下列步驟開啟。

1. 在警告視窗按「完成」。
2. 開啟「系統設定」→「隱私權與安全性」，往下捲到「安全性」，按「強制打開」（Open Anyway）。
3. 在確認視窗按「打開」。macOS 會記住這個 App 的例外設定。

[Apple 的開啟說明](https://support.apple.com/zh-tw/102445)

## 介面截圖

**主視窗**可以設定快捷鍵、技能時間與提醒。

![技能計時器主視窗，顯示六個技能和各自的快捷鍵](docs/screenshots/dashboard.png)

**浮動視窗**用不同顏色標示技能名稱。秒數平時是白色，剩下 5 秒時會轉紅。

![浮動視窗，魅惑的倒數剩 5 秒，以紅色提示](docs/screenshots/overlay.png)

## 怎麼用

### 共用按鍵

1. 在「編輯設定檔」為技能錄製按鍵，例如左 Shift 或右 Shift，再儲存。
2. 點主視窗的「共用按鍵：選擇遊戲」。第一次使用時，請在「系統設定 → 隱私權與安全性 → 輸入監控」允許技能計時器。
3. 在五秒內切到遊戲視窗。只有這個遊戲在前景時才會觸發計時，遊戲仍會收到同一次按鍵。按住不會重複啟動。

共用按鍵使用 F10 暫停／繼續與 F11 重設。若習慣以專用快捷鍵操作，可以從「快捷鍵模式」切換成「專用快捷鍵」。共用模式會記住所選遊戲，重開程式後只會為該遊戲啟用；可從「快捷鍵模式」重新選擇遊戲。

### 專用快捷鍵

先從「快捷鍵模式」選擇「專用快捷鍵（會占用按鍵）」，再按「啟用專用快捷鍵」。

- **技能快捷鍵** 開始或重跑目前設定檔的個別計時器。預設可用 F1–F9，也能自行指定單鍵。
- **F10** 暫停或繼續計時。
- **F11** 重設所有計時器並解除暫停。F11 被占用時，若 **F12** 可用就會改用 F12。兩個鍵都被占用時，可以按主視窗的「重設全部」。

啟用時，技能計時器會占用目前設定檔的技能快捷鍵、F10，以及可用的重設鍵。請避開遊戲或其他 App 正在使用的按鍵。如果鍵盤最上排平常是用來調亮度或音量，請按住 Fn 再按功能鍵。快捷鍵無須開啟「輸入監控」。如果 macOS 或其他 App 占用了某個快捷鍵，其他可用的按鍵仍會啟用。重設時會重新嘗試註冊先前無法使用的快捷鍵。使用主視窗按鈕顯示或隱藏浮動視窗。

拖曳浮動視窗左側的握把就能移動，也能在「浮動視窗設定」逐點微調，或即時調整視窗大小（60–180%）和背景透明度（0–90%）。技能名稱與倒數維持原有的清晰度。如果浮動視窗被獨佔全螢幕的遊戲蓋住，可以改用視窗或無邊框視窗模式。

### 設定檔與語音提醒

內建魅惑、白蛇、黑雷、反盾、活屍、小怪、聖盾七個技能。每個設定檔最多可放九個技能。要把聖盾加到既有設定檔，請在「編輯設定檔」點「新增計時器」，輸入「聖盾」和 75 秒，選擇可用的快捷鍵後儲存。要自訂快捷鍵，先選設定檔，進入「編輯設定檔」，點技能旁的按鍵，按一下想用的鍵，再按「儲存」。每個鍵只對應一個動作。若按鍵已分配給另一個技能，兩個技能會交換快捷鍵。浮動視窗和主視窗都依快捷鍵排序。可以自己改技能名稱、時間、快捷鍵與計時模式，也可以匯入或匯出 JSON 設定檔。第一次啟動時，程式會讀取舊版中符合這六個技能的設定檔，並把設定儲存在 `~/Library/Application Support/Skill Timer`。

每個技能剩下 5 秒時會提醒一次，例如「魅惑，五秒後」。如果兩個技能差不多同時到提醒時間，兩則語音可以同時播放。

## 回報問題與分支規則

歡迎透過 GitHub Issues 回報問題或提出建議。開發時先建立分支，再透過 Pull Request 提交變更。只有專案維護者可以將 Pull Request 合併到 `main`，所有人都無法直接推送到 `main`。

## 致謝

感謝 **oo_jump** 與協作者 **巴哈_波菜菜菜** 製作 [Countdown Timer Plus](https://github.com/a25896a321/Countdown_Timer_plus)。這個專案參考原作的使用方式，另外用 Swift 做成 macOS 版。

## 從原始碼編譯

需要 Apple 晶片、macOS 14 或更新版本，以及 Xcode 命令列工具。程式使用 Swift、SwiftUI、AppKit 和 AVFoundation，無須另外裝套件。

```sh
./test.sh
./build.sh
open "build/Skill Timer.app"
```

## English

Skill Timer is a native Mac app for tracking boss skills while you play. Start timers with global hotkeys, watch them in a floating overlay, and hear a short Taiwan Mandarin reminder five seconds before each skill is due. If you find it useful, click **⭐ Star** at the top right of this GitHub page.

### Download and install

**[Download Skill Timer for Apple silicon](https://github.com/chrischung0327/SkillTimer-macOS/releases/latest/download/SkillTimer-macOS-arm64.zip)** · [Release notes](https://github.com/chrischung0327/SkillTimer-macOS/releases/latest)

Requires an Apple silicon Mac and macOS 14 or later. Unzip the download and drag `Skill Timer.app` to Applications.

#### If macOS blocks the first launch

The current download has not been notarized by Apple. If you downloaded it from this project's GitHub Releases and trust that download, click **Done** in the warning. Open **System Settings → Privacy & Security**, scroll to **Security**, and click **Open Anyway**. Confirm with **Open**. macOS remembers the exception for this app. [Apple’s instructions](https://support.apple.com/en-us/102445)

See the [screenshots above](#介面截圖) for the main window and floating overlay.

### In-game controls

For shared keys, click **Shared Keys: Choose Game** and switch to the game within five seconds. Skill Timer remembers the selected game across restarts. Allow Skill Timer in **System Settings → Privacy & Security → Input Monitoring** when prompted. Only the selected foreground app can trigger timers in this mode. The same press still reaches the game, and holding it triggers the timer once. To bind Shift, select the skill's shortcut and tap the left or right Shift key.

For exclusive shortcut mode, use the controls below.

- **Skill shortcuts** start or restart timers in the active profile. The defaults are F1–F9, and you can assign your own single keys.
- **F10** pauses or resumes timers. **F11** resets all timers and clears pause. If F11 is occupied, the app uses **F12** when available. If both keys are occupied, use Reset All in the main window. Use the main window button to show or hide the overlay.
- Select Exclusive Shortcuts from the shortcut mode menu and enable them explicitly before switching to your game. While enabled, Skill Timer reserves the keys assigned in the current profile, F10, and the available reset key. Choose keys your game or other apps can spare. If the top row controls media or brightness, hold Fn or use standard function keys. A shortcut reserved by macOS or another app is skipped. Reset All retries shortcuts that could not be registered.

Drag the overlay by its handle or nudge its position in settings. Use Overlay Settings to adjust size from 60–180% and background transparency from 0–90% while the overlay is visible. Text stays fully opaque. The dashboard and overlay sort skills by shortcut. To change a shortcut, open the profile editor, click a skill’s shortcut button, press one key, and save. Choosing a key assigned to another skill swaps the two assignments. The skill names are color-coded, and the timer digits turn red in the final five seconds. Each skill has its own voice alert, and alerts can play simultaneously. If an exclusive fullscreen game covers the overlay, try windowed or borderless mode.

Each profile supports up to nine skills. Edit their names, durations, shortcuts, and modes, or import and export profiles as JSON. The app can load the matching six-skill profile from the earlier Mac port and saves its settings in `~/Library/Application Support/Skill Timer`.

### Feedback and branch policy

Use GitHub Issues to report bugs or suggest improvements. Start changes on a separate branch and open a pull request. Only the project maintainer can merge pull requests into `main`. Direct pushes to `main` are blocked for everyone.

### Credits

This Swift app was inspired by [Countdown Timer Plus](https://github.com/a25896a321/Countdown_Timer_plus), created by **oo_jump** with contributions from **巴哈_波菜菜菜**.

### Build from source

Requires Apple silicon, macOS 14 or later, and Xcode Command Line Tools. No third-party packages are required.

```sh
./test.sh
./build.sh
open "build/Skill Timer.app"
```

## 開發紀錄 · Dev log

### macOS 正式發布 · Production releases

日期以台灣時間為準。

| 發布日期 | 版本 | 主要更新 |
| --- | --- | --- |
| 2026-12-08 | [1.6.0](https://github.com/chrischung0327/SkillTimer-macOS/releases/tag/v1.6.0) | 浮動視窗大小與背景透明度可即時調整，並納入共用按鍵。 |
| 2026-12-07 | [1.4.2](https://github.com/chrischung0327/SkillTimer-macOS/releases/tag/v1.4.2) | 自訂單鍵、九個技能計時器，以及重設後重新註冊快捷鍵。 |
| 2026-12-06 | [1.2.0](https://github.com/chrischung0327/SkillTimer-macOS/releases/tag/v1.2.0) | 首個 macOS 公開下載版。 |

### 版本變更 · Version history

| 版本 | 更新內容 |
| --- | --- |
| **1.6.1** | 共用按鍵成為預設入口，並會記住所選遊戲。專用快捷鍵仍可手動開啟。 |
| **1.6.0** | 浮動視窗支援即時調整大小（60–180%）與背景透明度（0–90%）。技能名稱與倒數保持清晰，並納入先前預覽的共用按鍵。 |
| **1.5.0 預覽** | 支援共用按鍵與左右 Shift。所選遊戲在前景時，同一次按鍵能操作遊戲並觸發計時。 |
| **1.4.2** | 將「重設全部」移到 F11。F11 被占用時，若 F12 可用就會用它重設。浮動視窗由主視窗按鈕切換。重設時會解除暫停，並重新嘗試註冊先前無法使用的快捷鍵。 |
| **1.4.1** | 單一快捷鍵被占用時，其他可用的快捷鍵仍會保持啟用。主視窗會列出無法使用的按鍵。 |
| **1.4.0** | 每個設定檔都能自訂技能的單鍵快捷鍵。若按鍵已分配給另一個技能，兩個技能會交換快捷鍵。 |
| **1.3.1** | 主視窗和浮動視窗依快捷鍵排序。F1–F9 用於技能，F10–F12 保留給全域操作。 |
| **1.3.0** | 每個設定檔的上限從六個計時器提高到九個，內建設定加入 75 秒的「聖盾」。 |
| **1.2.0** | 首個 GitHub 公開下載版。加入繁中介面、提前 5 秒的台灣華語提醒、可同時播放的語音，以及最後 5 秒變紅的浮動倒數。 |
