# 技能計時器 · Skill Timer

為 Apple 晶片 Mac 製作的技能倒數工具。遊戲保持在前景時，可用快捷鍵啟動計時器，在浮動視窗查看倒數，並在技能即將施放前 5 秒聽到台灣華語提醒。

如果這個工具對你有幫助，歡迎在 GitHub 點個 Star。

## 遊戲快捷鍵

- **F1–F6**：開始或重新開始目前設定檔的計時器。
- **F7**：暫停或繼續。
- **F8**：顯示或隱藏浮動視窗。
- **F9**：重設全部計時器。

切換到遊戲前，先選擇「啟用遊戲快捷鍵」。啟用期間，F1–F9 由技能計時器使用。如果鍵盤最上排控制亮度或媒體，按住 Fn 或使用標準功能鍵。快捷鍵透過 macOS 原生註冊，無須開啟輸入監控。

拖曳浮動視窗左側的握把即可移動，也能在「浮動視窗設定」中逐點微調位置。浮動視窗不會搶走遊戲焦點。如果獨佔全螢幕的遊戲遮住浮動視窗，可切換成視窗或無邊框視窗模式。

## 設定檔與語音提醒

內建設定檔包含魅惑、白蛇、黑雷、反盾、活屍、小怪。可編輯技能名稱、時間、快捷鍵與模式，也可以匯入或匯出 JSON 設定檔。第一次啟動時會讀取舊版中符合這六個技能的設定檔，並在 `~/Library/Application Support/Skill Timer` 儲存本程式的設定。

每個技能各自在剩下 5 秒時播報一次，例如「魅惑，五秒後」。如果另一個技能在播報途中也到提醒時間，兩則語音會同時播放。技能名稱保留各自的顏色，秒數平時用白色，最後 5 秒轉紅。

## 編譯

需要 Apple 晶片、macOS 14 或更新版本，以及 Xcode 命令列工具。程式使用 Swift、SwiftUI、AppKit 和 AVFoundation，無第三方套件。

```sh
./test.sh
./build.sh
open "build/Skill Timer.app"
```

## 致謝

使用流程受到 **oo_jump** 與協作者 **巴哈_波菜菜菜** 的 [Countdown Timer Plus](https://github.com/a25896a321/Countdown_Timer_plus) 啟發。技能計時器使用獨立實作的 Swift 原始碼、新介面、系統圖示與系統語音。


## English

Skill Timer is a native Apple silicon Mac app for tracking boss skills while a game stays focused. Use the floating overlay to see each timer, and hear a short Taiwan Mandarin voice alert five seconds before the skill is due. If Skill Timer helps, star the repository on GitHub.

### In-game controls

- **F1–F6** start or restart the timers in the active profile.
- **F7** pauses or resumes timers, **F8** toggles the overlay, and **F9** resets all timers.
- Enable in-game hotkeys from the main window before switching to your game. macOS reserves these keys while enabled. If the top row controls media or brightness, hold Fn or use standard function keys.

Drag the overlay by its handle or nudge its position in settings. Each skill name has its own matching color in the dashboard and overlay. Timer digits are white and turn red in the final five seconds. Each skill gets its own five-second announcement, and announcements can play at the same time.

Edit each profile's skill names, durations, shortcuts, and modes, or import and export a profile as JSON. The app can load the matching six-skill profile from the earlier Mac port and stores its own settings in `~/Library/Application Support/Skill Timer`.

### Build

Requires Apple silicon, macOS 14 or later, and Xcode Command Line Tools. No third-party packages are required.

```sh
./test.sh
./build.sh
open "build/Skill Timer.app"
```

Inspired by [Countdown Timer Plus](https://github.com/a25896a321/Countdown_Timer_plus) by **oo_jump**, with contributions from **巴哈_波菜菜菜**.
