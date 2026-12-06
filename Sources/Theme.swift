import SwiftUI

enum Theme {
    static let background = Color(red: 0.045, green: 0.072, blue: 0.11)
    static let surface = Color(red: 0.078, green: 0.119, blue: 0.178)
    static let card = Color(red: 0.101, green: 0.151, blue: 0.22)
    static let line = Color(red: 0.19, green: 0.26, blue: 0.35)
    static let text = Color(red: 0.95, green: 0.97, blue: 0.99)
    static let muted = Color(red: 0.65, green: 0.74, blue: 0.82)
    static let accent = Color(red: 0.35, green: 0.90, blue: 0.77)
    static let amber = Color(red: 1.0, green: 0.77, blue: 0.43)
    static let urgency = Color(red: 1.0, green: 0.37, blue: 0.40)
    private static let colors: [Color] = [
        accent,
        Color(red: 0.41, green: 0.81, blue: 1.0),
        Color(red: 0.71, green: 0.63, blue: 1.0),
        amber,
        Color(red: 1.0, green: 0.56, blue: 0.69),
        Color(red: 0.76, green: 0.91, blue: 0.48),
        Color(red: 1.0, green: 0.9, blue: 0.52),
        Color(red: 0.54, green: 0.69, blue: 1.0),
        Color(red: 0.78, green: 0.87, blue: 0.92)
    ]

    static func skillColor(for key: Int) -> Color {
        guard let index = Skill.shortcutKeys.firstIndex(of: key) else { return text }
        return colors[index]
    }
}

func timeString(_ seconds: Int) -> String {
    let value = max(0, seconds)
    return String(format: "%d:%02d", value / 60, value % 60)
}

struct CommandButton: ButtonStyle {
    var prominent = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .foregroundStyle(prominent ? Theme.background : Theme.text)
            .background(prominent ? Theme.accent : Theme.card, in: RoundedRectangle(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(prominent ? .clear : Theme.line) }
            .opacity(configuration.isPressed ? 0.72 : 1)
            .contentShape(Rectangle())
    }
}

struct KeyTag: View {
    let key: Int
    var body: some View {
        Text("F\(key)").font(.system(size: 10, weight: .semibold, design: .monospaced))
            .foregroundStyle(Theme.muted)
            .padding(.horizontal, 6).padding(.vertical, 3)
            .background(Theme.background, in: RoundedRectangle(cornerRadius: 5))
            .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(Theme.line) }
    }
}
