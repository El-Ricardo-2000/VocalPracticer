//
//  ContentView.swift
//  VocalWarmup
//
//  Phase 2: choose a pattern, start note, and tempo, then play the pattern through.
//

import SwiftUI

struct ContentView: View {
    @State private var seq = Sequencer()

    /// The note to show large: the live one while playing, otherwise the start note.
    private var displayedNote: Int {
        if let step = seq.currentStep, step < seq.pattern.degrees.count {
            return seq.note(at: step)
        }
        return seq.startNote
    }

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            if let ci = seq.countIn {
                countInView(ci)
            } else {
                Text(NoteName.name(for: displayedNote))
                    .font(.system(size: 72, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
                    .animation(.snappy, value: displayedNote)
                    .foregroundStyle(seq.isPlaying ? Color.accentColor : .primary)
            }

            PatternView(seq: seq)

            VStack(spacing: 24) {
                patternPicker
                modeControl
                startNoteControl
                tempoControl
                countInToggle
            }
            .padding(.horizontal)

            playButton

            Spacer()

            creditFooter
        }
        .padding()
    }

    /// The count-in countdown: a big shrinking number, plus what each beat is doing.
    private func countInView(_ ci: CountInBeat) -> some View {
        VStack(spacing: 6) {
            Text("\(ci.remaining)")
                .font(.system(size: 72, weight: .bold, design: .rounded))
                .contentTransition(.numericText())
                .foregroundStyle(Color.accentColor)
                .animation(.snappy, value: ci.remaining)

            Label(ci.isTone ? "Your note: \(NoteName.name(for: ci.note))" : "Get ready…",
                  systemImage: ci.isTone ? "music.note" : "metronome")
                .font(.callout.weight(.medium))
                .foregroundStyle(.secondary)
                .contentTransition(.opacity)

            // One pip per count-in beat, lit as we tick through them.
            HStack(spacing: 8) {
                ForEach(0..<ci.total, id: \.self) { i in
                    let done = i >= ci.total - ci.remaining
                    Circle()
                        .fill(done ? Color.accentColor : Color.accentColor.opacity(0.2))
                        .frame(width: 9, height: 9)
                }
            }
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
        .transition(.opacity)
    }

    private var countInToggle: some View {
        Toggle(isOn: $seq.countInEnabled) {
            Text("Count-in").foregroundStyle(.secondary)
        }
        .disabled(seq.isPlaying)
    }

    /// Attribution required by the YDP Grand Piano SoundFont's CC BY 3.0 license.
    private var creditFooter: some View {
        Text("Piano: YDP Grand Piano (Yamaha Disklavier Pro) · FreePats · CC BY 3.0")
            .font(.caption2)
            .foregroundStyle(.tertiary)
            .multilineTextAlignment(.center)
    }

    private var patternPicker: some View {
        Picker("Pattern", selection: $seq.pattern) {
            ForEach(Pattern.all) { pattern in
                Text(pattern.name).tag(pattern)
            }
        }
        .pickerStyle(.menu)
        .disabled(seq.isPlaying)
    }

    private var modeControl: some View {
        Picker("Mode", selection: $seq.mode) {
            ForEach(PlaybackMode.allCases) { mode in
                Text(mode.label).tag(mode)
            }
        }
        .pickerStyle(.segmented)
        .disabled(seq.isPlaying)
    }

    private var startNoteControl: some View {
        HStack {
            Text("Start note").foregroundStyle(.secondary)
            Spacer()
            Button {
                if seq.startNote > NoteName.lowestMIDI { seq.startNote -= 1 }
            } label: {
                Image(systemName: "minus.circle.fill").font(.title2)
            }
            .disabled(seq.isPlaying || seq.startNote <= NoteName.lowestMIDI)

            Text(NoteName.name(for: seq.startNote))
                .font(.body.monospaced().bold())
                .frame(minWidth: 56)

            Button {
                if seq.startNote < NoteName.highestMIDI { seq.startNote += 1 }
            } label: {
                Image(systemName: "plus.circle.fill").font(.title2)
            }
            .disabled(seq.isPlaying || seq.startNote >= NoteName.highestMIDI)
        }
    }

    private var tempoControl: some View {
        VStack(spacing: 6) {
            HStack {
                Text("Tempo").foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(seq.bpm)) BPM").font(.body.monospacedDigit())
            }
            Slider(value: $seq.bpm, in: 20...300, step: 1)
        }
    }

    private var playButton: some View {
        Button {
            seq.toggle()
        } label: {
            Label(seq.isPlaying ? "Stop" : "Play",
                  systemImage: seq.isPlaying ? "stop.fill" : "play.fill")
                .font(.title2.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(seq.isPlaying ? Color.red : Color.accentColor,
                            in: RoundedRectangle(cornerRadius: 16))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 40)
    }
}

#Preview {
    ContentView()
}
