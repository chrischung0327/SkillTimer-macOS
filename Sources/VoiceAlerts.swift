import AVFoundation

@MainActor
final class VoiceAlerts {
    private let voice = AVSpeechSynthesisVoice(language: "zh-TW") ?? AVSpeechSynthesisVoice(language: "zh-CN")
    private let synth = AVSpeechSynthesizer()
    private var queue = WarningQueue()

    func tick(warnings: [SkillWarning], at time: TimeInterval) {
        queue.add(warnings, at: time)
        if !synth.isSpeaking, let alert = queue.next(at: time) {
            speak(alert)
        }
    }

    func preview(_ name: String) {
        stop()
        speak("\(name)，五秒後。")
    }

    func cancel(_ id: UUID) { queue.cancel(id) }

    func stop() {
        queue.discard()
        synth.stopSpeaking(at: .immediate)
    }

    private func speak(_ text: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = min(0.88, AVSpeechUtteranceMaximumSpeechRate)
        utterance.volume = 1
        synth.speak(utterance)
    }
}
