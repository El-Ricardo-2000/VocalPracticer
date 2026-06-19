//
//  NoteName.swift
//  VocalWarmup
//
//  Converts MIDI note numbers to scientific pitch names (C4 = middle C = MIDI 60).
//

import Foundation

enum NoteName {
    static let names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]

    /// Lowest and highest keys on a standard 88-key piano.
    static let lowestMIDI = 21   // A0
    static let highestMIDI = 108 // C8

    /// MIDI note number → name like "C4" or "F#3".
    /// Uses scientific pitch notation where middle C (MIDI 60) is C4.
    static func name(for midiNote: Int) -> String {
        let octave = midiNote / 12 - 1
        let pitch = names[midiNote % 12]
        return "\(pitch)\(octave)"
    }
}
