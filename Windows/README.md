# 技能計時器 · Windows 預覽版

將 Skill Timer 的計時方式帶到 Windows。保留小型浮動視窗、技能倒數及提前五秒的台灣華語提醒。Windows 版使用 C#、WPF 和 Windows 原生全域快捷鍵。

## 開啟程式

**[下載 Windows x64 預覽版](https://github.com/chrischung0327/SkillTimer-macOS/releases/download/windows-v0.1.0-preview/SkillTimer-Windows-x64-0.1.0-preview.zip)**

將 Windows x64 ZIP **整個解壓縮**，開啟資料夾內的 `SkillTimer.exe`。此套件內含 .NET 執行環境，適用於 64 位元 Windows 11。預覽版尚未簽署，浮動視窗、全域快捷鍵與語音仍待在 Windows 遊戲中實測。

1. 開啟「顯示浮動視窗」，拖曳左側握把移動，或勾選「精簡大小」。
2. 開啟「啟用遊戲快捷鍵」，再切回遊戲。
3. 預設 **F1–F7** 啟動或重跑個別技能，**F10** 暫停或繼續，**F11** 重設全部。重設也會解除暫停。
4. 在「編輯設定檔」點快捷鍵按鈕，按一下新按鍵再儲存。選到已使用的鍵會交換兩個動作。Windows 保留 F12。
5. 語音需要 Windows 可用的繁體中文語音。若主視窗提示找不到，就先在 Windows 語音設定新增對應語音。

啟用的單鍵快捷鍵會被程式占用，請避開遊戲正在使用的按鍵。主視窗會列出無法註冊的快捷鍵。全螢幕遊戲若遮住浮動視窗，可用無邊框視窗模式。

「匯入」接受 Windows 版 JSON 與可轉換快捷鍵的 macOS 版 JSON。若 Windows 版無法轉換 Mac 的鍵，先在 Mac 以功能鍵儲存並重新匯出。

## 編譯

需要 .NET 10 SDK。從儲存庫根目錄執行下列指令。跨平台可編譯，但 WPF 應用程式需在 Windows 上執行。

```sh
dotnet run --project Windows/SkillTimer.Checks
dotnet publish Windows/SkillTimer.Windows -c Release -r win-x64 --self-contained true
```

套件位於 `Windows/SkillTimer.Windows/bin/Release/net10.0-windows/win-x64/publish/`。

## 致謝

此版本以 Skill Timer 的介面及操作方式為基礎。感謝 **oo_jump** 與協作者 **巴哈_波菜菜菜** 的 [Countdown Timer Plus](https://github.com/a25896a321/Countdown_Timer_plus) 提供靈感。
