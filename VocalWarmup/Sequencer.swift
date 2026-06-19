//
//  Sequencer.swift
//  VocalWarmup
//
//  Drives playback: converts BPM into note timing, walks the selected pattern from the
//  start note, and reports the currently sounding step so the UI can follow along.
//
//  Playback modes:
//    • once   — play the pattern a single time
//    • loop   — repeat from the same start note until stopped
//    • ascend — repeat, climbing one semitone each cycle, until the top note would pass C8
//

import Foundation
import Observation

enum PlaybackMode: String, CaseIterable, Identifiable {
    case once
    case loop
    case ascend

    var id: String { rawValue }

    var label: String {
        switch self {
        case .once:   return "Once"
        case .loop:   return "Repeat"
        case .ascend: return "Ascend +½"
        }
    }
}

/// A single count-in beat, surfaced so the UI can show the countdown.
struct CountInBeat: Equatable {
    let remaining: Int      // beats left, counts down to 1
    let total: Int          // total count-in beats
    let isTone: Bool        // true = reference-pitch beat, false = metronome click
    let note: Int           // the reference MIDI note being previewed
}

@MainActor
@Observable
final class Sequencer {
    var bpm: Double = 100
    var startNote: Int = 60                 // C4 — the user's chosen "home" note
    var pattern: Pattern = Pattern.all[0]
    var mode: PlaybackMode = .once

    /// Play a 4-beat lead-in (reference tone ×2, then clicks ×2) before the pattern.
    var countInEnabled: Bool = UserDefaults.standard.object(forKey: "countInEnabled") as? Bool ?? true {
        didSet { UserDefaults.standard.set(countInEnabled, forKey: "countInEnabled") }
    }

    private(set) var isPlaying = false
    private(set) var currentStep: Int?      // index into pattern.degrees, nil when idle
    private(set) var playingStartNote: Int? // live base while playing (climbs in .ascend)
    private(set) var countIn: CountInBeat?   // non-nil only during the lead-in

    private let audio = AudioEngine()
    private var task: Task<Void, Never>?

    /// Beats of reference tone, then metronome clicks, that make up the lead-in.
    private let toneBeats = 2
    private let clickBeats = 2

    /// One beat per note.
    var secondsPerNote: Double { 60.0 / bpm }

    /// The base note the visuals should reflect: the live one while playing, else home.
    var activeStartNote: Int { playingStartNote ?? startNote }

    /// MIDI note for a given step of the current pattern.
    func note(at step: Int) -> Int {
        activeStartNote + pattern.degrees[step]
    }

    func toggle() { isPlaying ? stop() : play() }

    func play() {
        stop()
        isPlaying = true
        task = Task { await run() }
    }

    func stop() {
        task?.cancel()
        task = nil
        isPlaying = false
        currentStep = nil
        countIn = nil
        playingStartNote = nil          // return to the home start note
    }

    private func run() async {
        let degrees = pattern.degrees
        let top = pattern.topOffset
        var base = startNote

        // Lead-in: preview the first sung pitch, then tick the singer in on tempo.
        if countInEnabled {
            playingStartNote = base
            await runCountIn(referenceNote: base + (degrees.first ?? 0))
            countIn = nil
            if Task.isCancelled { return }
        }

        playLoop: while !Task.isCancelled {
            playingStartNote = base

            // One pass through the pattern.
            for (i, offset) in degrees.enumerated() {
                if Task.isCancelled { break }

                let midi = UInt8(clamping: base + offset)
                let beat = secondsPerNote   // re-read each step so BPM changes apply live
                let gate = beat * 0.9       // brief gap between notes for articulation

                currentStep = i
                audio.start(midiNote: midi)
                try? await Task.sleep(for: .seconds(gate))
                audio.stop(midiNote: midi)
                try? await Task.sleep(for: .seconds(beat - gate))
            }
            if Task.isCancelled { break }

            // Decide whether to continue.
            switch mode {
            case .once:
                break playLoop

            case .loop:
                currentStep = nil
                try? await Task.sleep(for: .seconds(secondsPerNote))   // rest one beat

            case .ascend:
                let next = base + 1
                if next + top > NoteName.highestMIDI { break playLoop } // would run off C8
                base = next
                currentStep = nil
                try? await Task.sleep(for: .seconds(secondsPerNote))
            }
        }

        if !Task.isCancelled {
            isPlaying = false
            currentStep = nil
            playingStartNote = nil
        }
    }

    /// The lead-in: `toneBeats` strikes of the first pitch (so the singer can find it),
    /// then `clickBeats` metronome ticks, all at the current tempo.
    private func runCountIn(referenceNote: Int) async {
        let total = toneBeats + clickBeats
        let midi = UInt8(clamping: referenceNote)

        for b in 0..<total {
            if Task.isCancelled { return }
            let isTone = b < toneBeats
            countIn = CountInBeat(remaining: total - b, total: total,
                                  isTone: isTone, note: referenceNote)

            let beat = secondsPerNote
            if isTone {
                let gate = beat * 0.85
                audio.start(midiNote: midi, velocity: 78)
                try? await Task.sleep(for: .seconds(gate))
                audio.stop(midiNote: midi)
                try? await Task.sleep(for: .seconds(beat - gate))
            } else {
                audio.click(accent: b == toneBeats)   // first click is the brighter downbeat
                try? await Task.sleep(for: .seconds(beat))
            }
        }
    }
}
