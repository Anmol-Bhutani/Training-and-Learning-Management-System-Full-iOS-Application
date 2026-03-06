import AVFoundation
import Combine

class VoiceOutputManager: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    @Published var isSpeaking = false
    
    override init() {
        super.init()
        synthesizer.delegate = self
    }
    
    func speak(_ text: String) {
        print("📢 VoiceOutputManager: Attempting to speak: \(text)")
        stop() // Stop any current speech
        
        // Configure Audio Session for maximum clarity and volume
        do {
            let session = AVAudioSession.sharedInstance()
            // Using .playback for consistent volume across device settings
            try session.setCategory(.playback, mode: .voicePrompt, options: [.duckOthers, .mixWithOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            print("🔊 VoiceOutputManager: Audio session optimized for loudness")
        } catch {
            print("❌ VoiceOutputManager: Failed to set audio session category: \(error)")
        }
        
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        utterance.pitchMultiplier = 1.0
        utterance.volume = 1.0 // Maximum OS volume
        utterance.preUtteranceDelay = 0.1
        
        synthesizer.speak(utterance)
    }
    
    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }
    
    // Delegate methods
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        print("🎙️ VoiceOutputManager: Speech started")
        DispatchQueue.main.async {
            self.isSpeaking = true
        }
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        print("✅ VoiceOutputManager: Speech finished")
        DispatchQueue.main.async {
            self.isSpeaking = false
        }
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        print("🛑 VoiceOutputManager: Speech cancelled")
        DispatchQueue.main.async {
            self.isSpeaking = false
        }
    }
}
