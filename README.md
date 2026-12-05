# Skill Timer

Skill Timer is an Apple silicon macOS app for tracking boss skills and other recurring events. Start a countdown from your game with a function key, track it on a compact floating overlay, and hear one spoken warning when the skill is five seconds away.

If Skill Timer helps, star this repository on GitHub.

## In-game controls

- **F1–F6** start or restart the timers in your active profile.
- **F7** pauses or resumes the timers.
- **F8** toggles the floating overlay.
- **F9** resets all timers.

Select **Enable in-game keys** before switching to your game. macOS reserves these keys while the option is enabled. If your top row controls brightness or media, hold Fn or use standard function keys. The in-game shortcuts use the macOS hotkey registration API and require no Input Monitoring access.

Drag the overlay by its handle or nudge it with the controls in **Overlay settings**. The overlay uses a nonactivating native panel so game focus stays where it is. For games that cover auxiliary windows in exclusive fullscreen, use windowed or borderless mode.

## Profiles and alerts

The included profile has the six user-supplied skills 魅惑、白蛇、黑雷、反盾、活屍、小怪. Edit names, durations, shortcuts, and timer modes, or import and export a profile as JSON. A matching saved six-skill profile from the previous Mac port is read on first launch. Skill Timer stores its own preferences in `~/Library/Application Support/Skill Timer`.

The overlay shows the numbers. The voice says the skill name and **五秒後** once, using an installed Mandarin voice. Skills due together can share one spoken warning. If a second warning is delayed by ongoing speech, it uses the actual seconds remaining. Stale warnings expire.

## Build

Requires Apple silicon, macOS 14 or later, and Xcode Command Line Tools. The app uses Swift, SwiftUI, AppKit, and AVFoundation. It has no third-party dependencies.

```sh
./test.sh
./build.sh
open "build/Skill Timer.app"
```

## Credit

Inspired by the workflow in [Countdown Timer Plus](https://github.com/a25896a321/Countdown_Timer_plus) by **oo_jump**, with contributions from **巴哈_波菜菜菜**. Skill Timer is a separate implementation with original Swift source, a new interface, system icons, and system speech synthesis.
