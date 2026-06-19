//
//  Pattern.swift
//  VocalWarmup
//
//  The five practice patterns, expressed as semitone offsets from the start note.
//  Offsets follow a major scale: 1=0, 2=2, 3=4, 4=5, 5=7, 6=9, 7=11, 8(octave)=12.
//

import Foundation

struct Pattern: Identifiable, Hashable {
    var id: String { name }
    let name: String
    let degrees: [Int]

    /// Highest semitone offset reached — used later to keep ascending mode on the keyboard.
    var topOffset: Int { degrees.max() ?? 0 }

    static let all: [Pattern] = [
        Pattern(name: "Octave Scale",          // 1-2-3-4-5-6-7-8 up & back
                degrees: [0, 2, 4, 5, 7, 9, 11, 12, 11, 9, 7, 5, 4, 2, 0]),
        Pattern(name: "Arpeggio",              // 1-3-5-8-5-3-1 up & back
                degrees: [0, 4, 7, 12, 7, 4, 0]),
        Pattern(name: "Five-Note Run",         // 1-2-3-4-5-4-3-2-1
                degrees: [0, 2, 4, 5, 7, 5, 4, 2, 0]),
        Pattern(name: "Triad",                 // 1-3-5-3-1
                degrees: [0, 4, 7, 4, 0]),
        Pattern(name: "Descending Five-Note",  // 5-4-3-2-1 (cool-down)
                degrees: [7, 5, 4, 2, 0]),
    ]
}
