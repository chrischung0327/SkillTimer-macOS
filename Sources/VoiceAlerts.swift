import AVFoundation

@MainActor
final class VoiceAlerts {
    private let voice = AVSpeechSynthesisVoice(language: "zh-TW") ?? AVSpeechSynthesisVoice(language: "zh-CN")
    private let previewVoice = AVSpeechSynthesizer()
    private var skillVoices: [UUID: AVSpeechSynthesizer] = [:]

    func tick(warnings: [SkillWarning], at time: TimeInterval) {
        for warning in warnings where warning.deadline > time {
            let synthesizer = skillVoices[warning.id] ?? AVSpeechSynthesizer()
            skillVoices[warning.id] = synthesizer
            if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }
            speak(warning.name, using: synthesizer)
        }
    }

    func preview(_ name: String) {
        previewVoice.stopSpeaking(at: .immediate)
        speak(name, using: previewVoice)
    }

    func cancel(_ id: UUID) {
        skillVoices.removeValue(forKey: id)?.stopSpeaking(at: .immediate)
    }

    func stop() {
        previewVoice.stopSpeaking(at: .immediate)
        for synthesizer in skillVoices.values { synthesizer.stopSpeaking(at: .immediate) }
        skillVoices.removeAll()
    }

    private func speak(_ name: String, using synthesizer: AVSpeechSynthesizer) {
        let utterance = AVSpeechUtterance(string: "\(name)，五秒後。")
        utterance.voice = voice
        utterance.rate = 0.59
        utterance.volume = 1
        synthesizer.speak(utterance)
    }
}
