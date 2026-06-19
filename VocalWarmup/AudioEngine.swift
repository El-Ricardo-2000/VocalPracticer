//
//  AudioEngine.swift
//  VocalWarmup
//
//  Wraps AVAudioEngine + AVAudioUnitSampler so we can play piano tones by MIDI note number.
//

import AVFoundation
import Observation

@Observable
final class AudioEngine {
    private let engine = AVAudioEngine()
    private let sampler = AVAudioUnitSampler()

    // A dedicated player node + pre-rendered buffers for the metronome count-in clicks,
    // kept separate from the piano sampler so a tick never collides with a sounding note.
    private let clickPlayer = AVAudioPlayerNode()
    private var clickBuffer: AVAudioPCMBuffer?       // normal tick
    private var accentBuffer: AVAudioPCMBuffer?      // brighter tick for the downbeat

    init() {
        engine.attach(sampler)
        engine.attach(clickPlayer)
        engine.connect(sampler, to: engine.mainMixerNode, format: nil)

        let clickFormat = engine.mainMixerNode.outputFormat(forBus: 0)
        engine.connect(clickPlayer, to: engine.mainMixerNode, format: clickFormat)

        configureSession()
        start()

        clickBuffer  = makeClickBuffer(format: clickFormat, frequency: 1600, gain: 0.45)
        accentBuffer = makeClickBuffer(format: clickFormat, frequency: 2100, gain: 0.55)
        clickPlayer.play()

        loadPianoSoundFont()
    }

    /// Load the grand-piano patch from the bundled YDP Grand Piano SoundFont
    /// (Yamaha Disklavier Pro samples, FreePats, CC BY 3.0).
    /// Falls back silently to the sampler's built-in sine voice if the file is missing.
    private func loadPianoSoundFont() {
        guard let url = Bundle.main.url(forResource: "YDP-GrandPiano", withExtension: "sf2") else {
            print("SoundFont not found in bundle; using default sampler voice.")
            return
        }
        do {
            // Single grand-piano preset at program 0; the melodic bank lives at MSB 0x79 / LSB 0x00.
            try sampler.loadSoundBankInstrument(
                at: url,
                program: 0,
                bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB),
                bankLSB: UInt8(kAUSampler_DefaultBankLSB)
            )
        } catch {
            print("SoundFont load error: \(error)")
        }
    }

    /// Route audio to the speaker even when the silent switch is on.
    private func configureSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
        } catch {
            print("Audio session error: \(error)")
        }
    }

    private func start() {
        do {
            try engine.start()
        } catch {
            print("Engine start error: \(error)")
        }
    }

    /// Begin sounding a note. Sustains until `stop(midiNote:)` is called.
    func start(midiNote: UInt8, velocity: UInt8 = 90) {
        sampler.startNote(midiNote, withVelocity: velocity, onChannel: 0)
    }

    /// Release a sounding note.
    func stop(midiNote: UInt8) {
        sampler.stopNote(midiNote, onChannel: 0)
    }

    /// Play a note for a fixed duration, then release it automatically.
    func playTone(midiNote: UInt8, velocity: UInt8 = 90, duration: TimeInterval = 0.8) {
        sampler.startNote(midiNote, withVelocity: velocity, onChannel: 0)
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self] in
            self?.sampler.stopNote(midiNote, onChannel: 0)
        }
    }

    /// Fire a short metronome tick (used during the count-in). `accent` plays the brighter
    /// downbeat tone.
    func click(accent: Bool = false) {
        guard let buffer = accent ? accentBuffer : clickBuffer else { return }
        clickPlayer.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
    }

    /// Synthesize a crisp click: a brief sine burst with a fast exponential decay.
    private func makeClickBuffer(format: AVAudioFormat, frequency: Double,
                                 gain: Double) -> AVAudioPCMBuffer? {
        let sampleRate = format.sampleRate
        let duration = 0.045
        let frames = AVAudioFrameCount(sampleRate * duration)
        guard frames > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let channels = buffer.floatChannelData else { return nil }
        buffer.frameLength = frames

        for n in 0..<Int(frames) {
            let t = Double(n) / sampleRate
            let envelope = exp(-t * 70)                       // snappy decay → "tick"
            let sample = Float(sin(2 * .pi * frequency * t) * envelope * gain)
            for ch in 0..<Int(format.channelCount) {
                channels[ch][n] = sample
            }
        }
        return buffer
    }
}
