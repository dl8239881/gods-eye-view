import AppKit
import Foundation

let size: CGFloat = 1024
let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()

guard let ctx = NSGraphicsContext.current?.cgContext else {
    fputs("No graphics context\n", stderr)
    exit(1)
}

let rect = CGRect(x: 0, y: 0, width: size, height: size)

// Deep Vice night background
ctx.setFillColor(NSColor(calibratedRed: 0.07, green: 0.02, blue: 0.12, alpha: 1).cgColor)
ctx.fill(rect)

// Neon radial glow
let colors = [
    NSColor(calibratedRed: 0.78, green: 0.22, blue: 0.95, alpha: 1).cgColor,
    NSColor(calibratedRed: 0.42, green: 0.08, blue: 0.62, alpha: 1).cgColor,
    NSColor(calibratedRed: 0.10, green: 0.03, blue: 0.18, alpha: 1).cgColor
] as CFArray
let space = CGColorSpaceCreateDeviceRGB()
if let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0, 0.45, 1]) {
    ctx.drawRadialGradient(
        gradient,
        startCenter: CGPoint(x: 512, y: 560),
        startRadius: 20,
        endCenter: CGPoint(x: 512, y: 512),
        endRadius: 620,
        options: [.drawsAfterEndLocation]
    )
}

// Soft teal rim light
ctx.setStrokeColor(NSColor(calibratedRed: 0.18, green: 0.92, blue: 0.86, alpha: 0.55).cgColor)
ctx.setLineWidth(28)
ctx.strokeEllipse(in: rect.insetBy(dx: 46, dy: 46))

// Inner rounded plate
let plate = CGRect(x: 168, y: 168, width: 688, height: 688)
let platePath = CGPath(roundedRect: plate, cornerWidth: 168, cornerHeight: 168, transform: nil)
ctx.addPath(platePath)
ctx.setFillColor(NSColor(calibratedRed: 0.16, green: 0.04, blue: 0.28, alpha: 0.92).cgColor)
ctx.fillPath()

ctx.addPath(platePath)
ctx.setStrokeColor(NSColor(calibratedRed: 1.0, green: 0.28, blue: 0.72, alpha: 0.85).cgColor)
ctx.setLineWidth(18)
ctx.strokePath()

// Original lowercase "b" mark — not a recreation of any existing logo
let font = NSFont(name: "AvenirNextCondensed-Heavy", size: 620)
    ?? NSFont.systemFont(ofSize: 620, weight: .heavy)
let attrs: [NSAttributedString.Key: Any] = [
    .font: font,
    .foregroundColor: NSColor.white
]
let letter = NSAttributedString(string: "b", attributes: attrs)
let textSize = letter.size()
let textOrigin = CGPoint(
    x: (size - textSize.width) / 2 - 8,
    y: (size - textSize.height) / 2 - 36
)

// Pink offset shadow for neon print feel
let shadow = NSAttributedString(string: "b", attributes: [
    .font: font,
    .foregroundColor: NSColor(calibratedRed: 1.0, green: 0.25, blue: 0.70, alpha: 0.55)
])
shadow.draw(at: CGPoint(x: textOrigin.x + 14, y: textOrigin.y - 10))
letter.draw(at: textOrigin)

image.unlockFocus()

guard
    let tiff = image.tiffRepresentation,
    let rep = NSBitmapImageRep(data: tiff),
    let png = rep.representation(using: .png, properties: [:])
else {
    fputs("Failed to encode PNG\n", stderr)
    exit(1)
}

let out = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "AppIcon.png"
try png.write(to: URL(fileURLWithPath: out))
print("Wrote \(out)")
