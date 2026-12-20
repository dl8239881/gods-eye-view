import AppKit
import Foundation

let size: CGFloat = 1024
let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()

guard let ctx = NSGraphicsContext.current?.cgContext else {
    fputs("No graphics context\n", stderr)
    exit(1)
}

let purple = NSColor(calibratedRed: 0.482, green: 0.247, blue: 0.949, alpha: 1)
ctx.setFillColor(purple.cgColor)
ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))

func capsule(_ rect: CGRect) {
    let path = CGPath(roundedRect: rect, cornerWidth: rect.height / 2, cornerHeight: rect.height / 2, transform: nil)
    ctx.addPath(path)
    ctx.setFillColor(NSColor.white.cgColor)
    ctx.fillPath()
}

// Original speed lines, drawn in the same visual language as a speedy lowercase b.
capsule(CGRect(x: 168, y: 610, width: 150, height: 36))
capsule(CGRect(x: 118, y: 500, width: 210, height: 36))
capsule(CGRect(x: 188, y: 390, width: 120, height: 36))

let font = NSFont.systemFont(ofSize: 620, weight: .heavy)
let rounded = font.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 620) } ?? font
let letter = NSAttributedString(string: "b", attributes: [
    .font: rounded,
    .foregroundColor: NSColor.white
])
let textSize = letter.size()
letter.draw(at: CGPoint(x: (size - textSize.width) / 2 + 70, y: (size - textSize.height) / 2 - 20))

image.unlockFocus()

guard
    let tiff = image.tiffRepresentation,
    let rep = NSBitmapImageRep(data: tiff),
    let png = rep.representation(using: .png, properties: [:])
else {
    fputs("Failed to encode PNG\n", stderr)
    exit(1)
}

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"
try png.write(to: URL(fileURLWithPath: out))
print("Wrote \(out)")
