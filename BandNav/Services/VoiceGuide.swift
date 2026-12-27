import Foundation
import AVFoundation

final class VoiceGuide: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String, enabled: Bool) {
        guard enabled else { return }
        let cleaned = expandIndonesianAbbreviations(text).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }

        configureAudioSession(active: true)

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        let utterance = AVSpeechUtterance(string: cleaned)
        utterance.voice = AVSpeechSynthesisVoice(language: "id-ID")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 1.02
        utterance.volume = 1.0
        synthesizer.speak(utterance)
    }

    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        configureAudioSession(active: false)
    }

    func speakTest() {
        speak("Belok kanan sekarang ke Jalan Sudirman.", enabled: true)
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        configureAudioSession(active: false)
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        configureAudioSession(active: false)
    }

    private func configureAudioSession(active: Bool) {
        let session = AVAudioSession.sharedInstance()
        do {
            if active {
                try session.setCategory(
                    .playback,
                    mode: .voicePrompt,
                    options: [.duckOthers, .interruptSpokenAudioAndMixWithOthers]
                )
                try session.setActive(true)
            } else {
                try session.setActive(false, options: .notifyOthersOnDeactivation)
            }
        } catch {
            // Audio session activation may fail in simulator/restricted states; ignore safely
        }
    }

    private func expandIndonesianAbbreviations(_ text: String) -> String {
        var result = text
        let replacements: [(String, String)] = [
            ("Jl. ", "Jalan "),
            ("Jln. ", "Jalan "),
            ("Gg. ", "Gang "),
            ("Kp. ", "Kampung "),
            ("Simp. ", "Simpang "),
            ("Dr. ", "Dokter "),
            ("Jend. ", "Jenderal ")
        ]
        for (abbr, full) in replacements {
            result = result.replacingOccurrences(of: abbr, with: full, options: .caseInsensitive)
        }
        return result
    }
}
