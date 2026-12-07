# 技能計時器 · Windows 預覽版

將 Skill Timer 的計時方式帶到 Windows。保留小型浮動視窗、技能倒數及提前五秒的台灣華語提醒。Windows 版使用 C#、WPF 和 Windows 原生全域快捷鍵。

## 開啟程式

**[下載 Windows x64 預覽版](https://github.com/chrischung0327/SkillTimer-macOS/releases/download/windows-v0.3.0-preview/SkillTimer-Windows-x64-0.3.0-preview.zip)**

將 Windows x64 ZIP **整個解壓縮**，開啟資料夾內的 `SkillTimer.exe`。此套件內含 .NET 執行環境，適用於 64 位元 Windows 11。預覽版尚未簽署，浮動視窗、全域快捷鍵與語音仍待在 Windows 遊戲中實測。

1. 開啟「顯示浮動視窗」，拖曳左側握把移動。主視窗可即時調整大小（60–180%）及背景透明度（0–90%），技能名稱與秒數維持清晰。
2. 點「共用按鍵：選擇遊戲」，在五秒內切到遊戲。共用按鍵只在所選遊戲位於前景時生效，遊戲也會照常收到同一個按鍵。
3. 預設 **F1–F7** 啟動或重跑個別技能，**F10** 暫停或繼續，**F11** 重設全部。重設也會解除暫停。
4. 在「編輯設定檔」點快捷鍵按鈕，按一下新按鍵再儲存。選到已使用的鍵會交換兩個動作。共用模式可指定左 Shift 或右 Shift，按住時只觸發一次。Windows 保留 F12。
5. 語音需要 Windows 可用的繁體中文語音。若主視窗提示找不到，就先在 Windows 語音設定新增對應語音。

若選擇「專用快捷鍵」，程式會占用指定的按鍵，並列出無法註冊的按鍵。每次重新開啟程式後可重新選擇遊戲。全螢幕遊戲若遮住浮動視窗，可用無邊框視窗模式。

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
