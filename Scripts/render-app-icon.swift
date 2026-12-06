// Draws the app icon: a cup seen from above, three-quarters full of coffee,
// filling clockwise like the drip timer.
//
// Writes the light, dark and tinted 1024x1024 PNGs into AppIcon.appiconset,
// replacing the ones there. iOS rounds the corners, so the images are square.
//
// Run from anywhere:
//     swift Scripts/render-app-icon.swift
// or pass another folder to write the PNGs there instead.

import AppKit

struct Palette { let bg, rim, empty, coffee: UInt32 }

func color(_ hex: UInt32) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

func render(_ p: Palette, to path: String) {
    let size = 1024
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    // Work in the 120-unit design space, y pointing down.
    ctx.translateBy(x: 0, y: CGFloat(size))
    ctx.scaleBy(x: CGFloat(size) / 120, y: -CGFloat(size) / 120)

    ctx.setFillColor(color(p.bg)); ctx.fill(CGRect(x: 0, y: 0, width: 120, height: 120))
    // Handle, behind the cup.
    ctx.setFillColor(color(p.rim))
    ctx.addPath(CGPath(roundedRect: CGRect(x: 84, y: 51, width: 24, height: 18), cornerWidth: 9, cornerHeight: 9, transform: nil)); ctx.fillPath()
    // Rim, then the empty cup.
    ctx.fillEllipse(in: CGRect(x: 20, y: 24, width: 72, height: 72))
    ctx.setFillColor(color(p.empty)); ctx.fillEllipse(in: CGRect(x: 27, y: 31, width: 58, height: 58))
    // Coffee, swept clockwise from 12 o'clock to 9 o'clock.
    let center = CGPoint(x: 56, y: 60)
    let sweep = CGMutablePath()
    sweep.move(to: center)
    sweep.addLine(to: CGPoint(x: 56, y: 31))
    sweep.addArc(center: center, radius: 29, startAngle: -.pi / 2, endAngle: .pi, clockwise: false)
    sweep.closeSubpath()
    ctx.setFillColor(color(p.coffee)); ctx.addPath(sweep); ctx.fillPath()

    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

let iconSet = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("Coffee Recipe/Assets.xcassets/AppIcon.appiconset").path
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : iconSet
render(Palette(bg: 0xEADDC9, rim: 0xFFFFFF, empty: 0xF3ECE3, coffee: 0x6B3E26), to: out + "/Light Icon.png")
render(Palette(bg: 0x241812, rim: 0x4A372D, empty: 0x2F2119, coffee: 0xC8925E), to: out + "/Dark Icon.png")
render(Palette(bg: 0x000000, rim: 0x6E6E6E, empty: 0x2C2C2C, coffee: 0xFFFFFF), to: out + "/Light Icon 1.png")  // The tinted icon: iOS adds the tint.
print("Wrote the light, dark and tinted icons to \(out)")
