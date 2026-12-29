import AVFoundation
import UIKit

/// Vibration and sound of the celebrations, each one switchable in Ajustes.
@MainActor
final class Feedback {
    private let settings: AppSettings
    private let sound = CelebrationSound()

    init(settings: AppSettings) {
        self.settings = settings
    }

    /// A mission done: a short tap.
    func missionDone() {
        guard settings.vibrates else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    /// A full-screen celebration: success vibration and the short sound.
    func celebrate() {
        if settings.vibrates { UINotificationFeedbackGenerator().notificationOccurred(.success) }
        if settings.playsSounds { sound.play() }
    }
}

/// An original two-note chime, synthesized on the fly (no audio file).
/// The `ambient` category follows the silent switch and mixes with other audio.
@MainActor
final class CelebrationSound {
    private var engine: AVAudioEngine?
    private var player: AVAudioPlayerNode?
    private var buffer: AVAudioPCMBuffer?

    func play() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            if engine == nil { try prepare() }
            guard let player, let buffer, let engine else { return }
            if !engine.isRunning { try engine.start() }
            player.scheduleBuffer(buffer, at: nil, options: .interrupts)
            player.play()
        } catch {
            // No sound is fine: the celebration still shows and vibrates.
        }
    }

    private func prepare() throws {
        let engine = AVAudioEngine()
        let player = AVAudioPlayerNode()
        let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0.5
        self.buffer = Self.chime(format: format)
        self.engine = engine
        self.player = player
    }

    /// Two plucked notes a fifth apart (A5, then E6), with a soft overtone and a fast decay.
    static func chime(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let rate = format.sampleRate
        let notes: [(start: Double, frequency: Double, length: Double)] = [(0, 880, 0.18), (0.11, 1318.5, 0.42)]
        let total = notes.map { $0.start + $0.length }.max() ?? 0
        let frames = AVAudioFrameCount(total * rate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames), let samples = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frames
        for i in 0..<Int(frames) { samples[i] = 0 }
        for note in notes {
            let first = Int(note.start * rate)
            let count = Int(note.length * rate)
            for n in 0..<count where first + n < Int(frames) {
                let t = Double(n) / rate
                let attack = min(1, t / 0.005)
                let decay = exp(-t * 9)
                let wave = sin(2 * .pi * note.frequency * t) + 0.25 * sin(4 * .pi * note.frequency * t)
                samples[first + n] += Float(0.35 * attack * decay * wave)
            }
        }
        return buffer
    }
}
