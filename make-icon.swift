//
//  make-icon.swift  —  VocalWarmup app-icon generator (re-runnable)
//
//  Renders the app icon with CoreGraphics: a warm "warm-up" sunrise gradient behind a
//  glowing, rising pitch-contour — a swoop of note-dots joined by a line, echoing the
//  app's own PatternView. Produces light / dark / tinted variants for iOS 18+.
//
//  Usage:  swift make-icon.swift  [output-dir]
//          (defaults to ./VocalWarmup/Assets.xcassets/AppIcon.appiconset)
//

import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let W = 1024
let cs = CGColorSpaceCreateDeviceRGB()

func color(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) -> CGColor {
    CGColor(srgbRed: r/255, green: g/255, blue: b/255, alpha: a)
}

enum Variant { case light, dark, tinted }

/// The rising vocal contour — climbs from lower-left and crests upper-right.
let contour: [CGPoint] = [
    CGPoint(x: 170, y: 720),
    CGPoint(x: 300, y: 648),
    CGPoint(x: 430, y: 545),
    CGPoint(x: 548, y: 430),
    CGPoint(x: 652, y: 348),
    CGPoint(x: 756, y: 312),
    CGPoint(x: 858, y: 332),
]

/// Smooth Catmull-Rom path through the points.
func smoothPath(_ pts: [CGPoint]) -> CGPath {
    let path = CGMutablePath()
    guard pts.count > 1 else { return path }
    path.move(to: pts[0])
    for i in 0..<(pts.count - 1) {
        let p0 = pts[max(i - 1, 0)]
        let p1 = pts[i]
        let p2 = pts[i + 1]
        let p3 = pts[min(i + 2, pts.count - 1)]
        let c1 = CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6)
        let c2 = CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6)
        path.addCurve(to: p2, control1: c1, control2: c2)
    }
    return path
}

func render(_ variant: Variant) -> CGImage {
    let ctx = CGContext(data: nil, width: W, height: W, bitsPerComponent: 8,
                        bytesPerRow: 0, space: cs,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    // Top-left origin, y growing downward (matches the contour coordinates above).
    ctx.translateBy(x: 0, y: CGFloat(W))
    ctx.scaleBy(x: 1, y: -1)

    // --- Background gradient ---
    let bgColors: [CGColor]
    switch variant {
    case .light:
        bgColors = [color(255, 196, 138), color(247, 124, 110), color(120, 56, 120)]
    case .dark:
        bgColors = [color(58, 40, 74), color(38, 24, 52), color(18, 12, 30)]
    case .tinted:
        bgColors = [color(34, 34, 34), color(12, 12, 12)]
    }
    let locations: [CGFloat] = bgColors.count == 3 ? [0, 0.55, 1] : [0, 1]
    let bg = CGGradient(colorsSpace: cs, colors: bgColors as CFArray, locations: locations)!
    ctx.drawLinearGradient(bg, start: CGPoint(x: 512, y: 0),
                           end: CGPoint(x: 512, y: 1024), options: [])

    // --- Radiating sound rings from the first (lowest) note ---
    let origin = contour[0]
    ctx.setLineCap(.round)
    for (i, radius) in [150.0, 250.0, 350.0, 460.0].enumerated() {
        let alpha = 0.20 - Double(i) * 0.045
        ctx.setStrokeColor(color(255, 255, 255, max(alpha, 0.03)))
        ctx.setLineWidth(7)
        ctx.addArc(center: origin, radius: radius, startAngle: -1.15,
                   endAngle: 0.15, clockwise: false)
        ctx.strokePath()
    }

    // --- The connecting contour line, with a soft glow ---
    let glow: CGColor = variant == .light ? color(255, 224, 150, 0.9)
                                          : color(255, 210, 150, 0.8)
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: 26, color: glow)
    ctx.setStrokeColor(color(255, 255, 255))
    ctx.setLineWidth(26)
    ctx.setLineJoin(.round)
    ctx.setLineCap(.round)
    ctx.addPath(smoothPath(contour))
    ctx.strokePath()
    ctx.restoreGState()

    // --- Note dots: grow slightly toward the crest, the peak one brightest ---
    let peak = contour.count - 2
    for (i, p) in contour.enumerated() {
        let r = 24.0 + Double(i) * 2.5
        if i == peak {
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 34, color: color(255, 230, 150, 0.95))
            ctx.setFillColor(color(255, 255, 255))
            ctx.fillEllipse(in: CGRect(x: p.x - r - 6, y: p.y - r - 6,
                                       width: (r + 6) * 2, height: (r + 6) * 2))
            ctx.restoreGState()
        } else {
            ctx.setFillColor(color(255, 255, 255))
            ctx.fillEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
            // warm inner accent ring
            ctx.setStrokeColor(color(247, 150, 90, 0.55))
            ctx.setLineWidth(6)
            ctx.strokeEllipse(in: CGRect(x: p.x - r + 8, y: p.y - r + 8,
                                         width: (r - 8) * 2, height: (r - 8) * 2))
        }
    }

    return ctx.makeImage()!
}

func write(_ image: CGImage, to path: String) {
    let url = URL(fileURLWithPath: path) as CFURL
    let dest = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    CGImageDestinationFinalize(dest)
    print("wrote \(path)")
}

let outDir = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "VocalWarmup/Assets.xcassets/AppIcon.appiconset"

write(render(.light),  to: "\(outDir)/icon-1024.png")
write(render(.dark),   to: "\(outDir)/icon-1024-dark.png")
write(render(.tinted), to: "\(outDir)/icon-1024-tinted.png")

// --- Asset-catalog manifest referencing the three variants ---
let contents = """
{
  "images" : [
    {
      "filename" : "icon-1024.png",
      "idiom" : "universal",
      "platform" : "ios",
      "size" : "1024x1024"
    },
    {
      "appearances" : [
        { "appearance" : "luminosity", "value" : "dark" }
      ],
      "filename" : "icon-1024-dark.png",
      "idiom" : "universal",
      "platform" : "ios",
      "size" : "1024x1024"
    },
    {
      "appearances" : [
        { "appearance" : "luminosity", "value" : "tinted" }
      ],
      "filename" : "icon-1024-tinted.png",
      "idiom" : "universal",
      "platform" : "ios",
      "size" : "1024x1024"
    }
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}
"""
try! contents.write(toFile: "\(outDir)/Contents.json", atomically: true, encoding: .utf8)
print("wrote \(outDir)/Contents.json")
