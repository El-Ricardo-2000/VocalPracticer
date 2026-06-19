//
//  PatternView.swift
//  VocalWarmup
//
//  Visualizes the active pattern as a pitch contour: one chip per step, placed higher
//  or lower by pitch, labeled with its note name. The sounding step lights up and the
//  row auto-scrolls to keep it centered.
//

import SwiftUI

struct PatternView: View {
    let seq: Sequencer

    private let laneHeight: CGFloat = 170
    private let chipHeight: CGFloat = 44
    private let chipWidth: CGFloat = 46

    private let spacing: CGFloat = 6
    private let hPad: CGFloat = 16

    private var degrees: [Int] { seq.pattern.degrees }
    private var lowest: Int { degrees.min() ?? 0 }
    private var highest: Int { degrees.max() ?? 0 }

    /// Vertical offset from the top of the lane for a given semitone offset.
    private func topInset(for offset: Int) -> CGFloat {
        let range = highest - lowest
        let t = range == 0 ? 0.5 : CGFloat(offset - lowest) / CGFloat(range)
        let travel = laneHeight - chipHeight
        return (1 - t) * travel
    }

    /// Center point of the chip at `index` within the scrolling content.
    private func center(_ index: Int) -> CGPoint {
        let x = hPad + CGFloat(index) * (chipWidth + spacing) + chipWidth / 2
        let y = topInset(for: degrees[index]) + chipHeight / 2
        return CGPoint(x: x, y: y)
    }

    private var contentWidth: CGFloat {
        let n = CGFloat(degrees.count)
        return n * chipWidth + max(0, n - 1) * spacing + hPad * 2
    }

    /// Path threading every chip center, in order.
    private var contourPath: Path {
        Path { p in
            for i in degrees.indices {
                let pt = center(i)
                if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
        }
    }

    /// Path covering only the notes already played (up to and including the current step).
    private func playedPath(upTo step: Int) -> Path {
        Path { p in
            for i in 0...min(step, degrees.count - 1) {
                let pt = center(i)
                if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
        }
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                ZStack(alignment: .topLeading) {
                    contourLayer
                    HStack(spacing: spacing) {
                        ForEach(Array(degrees.enumerated()), id: \.offset) { index, offset in
                            chip(index: index, offset: offset)
                                .id(index)
                        }
                    }
                    .padding(.horizontal, hPad)
                }
                .frame(width: contentWidth, height: laneHeight)
            }
            .onChange(of: seq.currentStep) { _, step in
                guard let step else { return }
                withAnimation(.snappy) {
                    proxy.scrollTo(step, anchor: .center)
                }
            }
        }
        .frame(height: laneHeight)
    }

    /// The connecting contour: a faint full line, with the played portion lit in the accent color.
    private var contourLayer: some View {
        ZStack(alignment: .topLeading) {
            contourPath
                .stroke(Color.accentColor.opacity(0.4),
                        style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
            if let step = seq.currentStep, step > 0 {
                playedPath(upTo: step)
                    .stroke(Color.accentColor,
                            style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
                    .animation(.snappy, value: step)
            }
        }
        .frame(width: contentWidth, height: laneHeight)
    }

    private func chip(index: Int, offset: Int) -> some View {
        let isActive = seq.currentStep == index
        let note = seq.activeStartNote + offset

        return VStack {
            Text(NoteName.name(for: note))
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(isActive ? .white : .primary)
                .frame(width: chipWidth, height: chipHeight)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(isActive ? Color.accentColor : Color(.secondarySystemBackground))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(Color.accentColor.opacity(isActive ? 0 : 0.25), lineWidth: 1)
                )
                .scaleEffect(isActive ? 1.18 : 1.0)
                .shadow(color: isActive ? Color.accentColor.opacity(0.5) : .clear,
                        radius: 8, y: 2)
                .padding(.top, topInset(for: offset))
            Spacer(minLength: 0)
        }
        .frame(width: chipWidth, height: laneHeight)
        .animation(.snappy, value: isActive)
    }
}
