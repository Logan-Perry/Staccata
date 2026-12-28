//
//  SilentAudio.swift
//  Staccata
//

#if DEBUG
import AVFAudio
import Foundation

/// Plays nothing, so iOS keeps the app running and the Live Activity moving while it is being tested.
///
/// Debug builds only. Apple rejects apps that do this. Later, updates come from a server.
final class SilentAudio {
    static let shared = SilentAudio()

    private var engine: AVAudioEngine?
    private var isOn = false
    private var watching: [Task<Void, Never>] = []

    func start() {
        guard !isOn else { return }
        isOn = true
        play()
        let center = NotificationCenter.default
        watching = [
            // After a phone call.
            Task { [weak self] in
                for await note in center.notifications(named: AVAudioSession.interruptionNotification) {
                    let type = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt).flatMap(AVAudioSession.InterruptionType.init)
                    if type == .ended { self?.play() }
                }
            },
            // Other headphones, or a restart of the system's audio.
            Task { [weak self] in
                for await _ in center.notifications(named: .AVAudioEngineConfigurationChange) { self?.play() }
            },
            Task { [weak self] in
                for await _ in center.notifications(named: AVAudioSession.mediaServicesWereResetNotification) { self?.play() }
            }
        ]
    }

    func stop() {
        guard isOn else { return }
        isOn = false
        watching.forEach { $0.cancel() }
        watching = []
        engine?.stop()
        engine = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func play() {
        guard isOn else { return }
        engine?.stop()
        do {
            let session = AVAudioSession.sharedInstance()
            // Mixing, so music keeps playing.
            try session.setCategory(.playback, options: .mixWithOthers)
            try session.setActive(true)
            let engine = AVAudioEngine(), player = AVAudioPlayerNode()
            engine.attach(player)
            let format = engine.mainMixerNode.outputFormat(forBus: 0)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            guard format.sampleRate > 0,
                  let silence = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(format.sampleRate))
            else { return }
            // A new buffer is all zeros.
            silence.frameLength = silence.frameCapacity
            try engine.start()
            player.scheduleBuffer(silence, at: nil, options: .loops)
            player.play()
            self.engine = engine
        } catch {
            print("The Live Activity will stop when the app is closed: \(error)")
        }
    }
}
#endif
