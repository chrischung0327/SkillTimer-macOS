import AVFoundation

@MainActor
final class VoiceAlerts {
    private let voice = AVSpeechSynthesisVoice(language: "zh-TW") ?? AVSpeechSynthesisVoice(language: "zh-CN")
    private let synth = AVSpeechSynthesizer()
    private var pending: [SkillWarning] = []

    func tick(warnings: [SkillWarning], at time: TimeInterval) {
        pending.removeAll { $0.deadline - time <= 1 }
        pending.append(contentsOf: warnings)
        guard !synth.isSpeaking, let first = pending.min(by: { $0.deadline < $1.deadline }) else { return }
        let group = pending.filter { abs($0.deadline - first.deadline) < 0.25 }
        let ids = Set(group.map(\.id))
        pending.removeAll { ids.contains($0.id) }
        let remaining = max(1, Int(ceil(first.deadline - time)))
        let names = group.map(\.name).joined(separator: "、")
        speak("\(names)，\(remaining)秒後。")
    }

    func preview(_ name: String) {
        stop()
        speak("\(name)，五秒後。")
    }

    func cancel(_ id: UUID) { pending.removeAll { $0.id == id } }

    func stop() {
        pending.removeAll()
        synth.stopSpeaking(at: .immediate)
    }

    private func speak(_ text: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = 0.48
        synth.speak(utterance)
    }
}
