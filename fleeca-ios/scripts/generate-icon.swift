import AppKit
import Foundation

enum IconOption: String {
    case vault, shield, monogram
}

func png(from image: NSImage, to path: String) {
    guard
        let tiff = image.tiffRepresentation,
        let rep = NSBitmapImageRep(data: tiff),
        let data = rep.representation(using: .png, properties: [:])
    else {
        fputs("Failed to encode \(path)\n", stderr)
        exit(1)
    }
    try! data.write(to: URL(fileURLWithPath: path))
}

func makeImage(size: CGFloat, draw: (CGContext, CGFloat) -> Void) -> NSImage {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()
    guard let ctx = NSGraphicsContext.current?.cgContext else {
        fputs("No graphics context\n", stderr)
        exit(1)
    }
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high
    draw(ctx, size)
    image.unlockFocus()
    return image
}

func fillGradient(_ ctx: CGContext, rect: CGRect, colors: [NSColor], start: CGPoint, end: CGPoint) {
    let cg = colors.map { $0.cgColor } as CFArray
    let space = CGColorSpaceCreateDeviceRGB()
    guard let gradient = CGGradient(colorsSpace: space, colors: cg, locations: nil) else { return }
    ctx.saveGState()
    ctx.addRect(rect)
    ctx.clip()
    ctx.drawLinearGradient(gradient, start: start, end: end, options: [])
    ctx.restoreGState()
}

func fillRadial(_ ctx: CGContext, center: CGPoint, radius: CGFloat, colors: [NSColor]) {
    let cg = colors.map { $0.cgColor } as CFArray
    let space = CGColorSpaceCreateDeviceRGB()
    guard let gradient = CGGradient(colorsSpace: space, colors: cg, locations: nil) else { return }
    ctx.drawRadialGradient(
        gradient,
        startCenter: center,
        startRadius: 0,
        endCenter: center,
        endRadius: radius,
        options: [.drawsAfterEndLocation]
    )
}

func fillRounded(_ ctx: CGContext, rect: CGRect, radius: CGFloat, color: NSColor) {
    ctx.setFillColor(color.cgColor)
    ctx.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
    ctx.fillPath()
}

func drawBackground(_ ctx: CGContext, size: CGFloat, top: NSColor, mid: NSColor, bottom: NSColor) {
    fillGradient(
        ctx,
        rect: CGRect(x: 0, y: 0, width: size, height: size),
        colors: [top, mid, bottom],
        start: CGPoint(x: size * 0.15, y: size),
        end: CGPoint(x: size * 0.9, y: 0)
    )
    ctx.saveGState()
    fillRadial(
        ctx,
        center: CGPoint(x: size * 0.32, y: size * 0.78),
        radius: size * 0.62,
        colors: [
            NSColor.white.withAlphaComponent(0.16),
            NSColor.white.withAlphaComponent(0.0)
        ]
    )
    ctx.restoreGState()
    ctx.saveGState()
    fillRadial(
        ctx,
        center: CGPoint(x: size * 0.82, y: size * 0.12),
        radius: size * 0.7,
        colors: [
            NSColor.black.withAlphaComponent(0.28),
            NSColor.black.withAlphaComponent(0.0)
        ]
    )
    ctx.restoreGState()
}

func drawGeometricF(_ ctx: CGContext, size: CGFloat, color: NSColor, scale: CGFloat = 1, offset: CGPoint = .zero) {
    ctx.saveGState()
    ctx.translateBy(x: size * 0.5 + offset.x, y: size * 0.5 + offset.y)
    ctx.scaleBy(x: scale, y: scale)
    ctx.translateBy(x: -size * 0.5, y: -size * 0.5)

    let stemX = size * 0.355
    let stemW = size * 0.118
    let topY = size * 0.655
    let botY = size * 0.275
    let armW = size * 0.305
    let armH = size * 0.102
    let radius = size * 0.018

    ctx.setShadow(offset: CGSize(width: 0, height: -size * 0.012), blur: size * 0.028, color: NSColor.black.withAlphaComponent(0.28).cgColor)
    fillRounded(ctx, rect: CGRect(x: stemX, y: botY, width: stemW, height: topY - botY + armH), radius: radius, color: color)
    fillRounded(ctx, rect: CGRect(x: stemX, y: topY, width: armW, height: armH), radius: radius, color: color)
    fillRounded(ctx, rect: CGRect(x: stemX, y: size * 0.455, width: armW * 0.76, height: armH * 0.92), radius: radius, color: color)
    ctx.setShadow(offset: .zero, blur: 0, color: nil)

    fillRounded(
        ctx,
        rect: CGRect(x: stemX + stemW * 0.18, y: topY + armH * 0.55, width: armW * 0.72, height: armH * 0.18),
        radius: armH * 0.08,
        color: NSColor.white.withAlphaComponent(0.28)
    )
    ctx.restoreGState()
}

func drawVault(_ ctx: CGContext, size: CGFloat) {
    drawBackground(
        ctx,
        size: size,
        top: NSColor(calibratedRed: 0.20, green: 0.66, blue: 0.34, alpha: 1),
        mid: NSColor(calibratedRed: 0.08, green: 0.42, blue: 0.20, alpha: 1),
        bottom: NSColor(calibratedRed: 0.03, green: 0.16, blue: 0.08, alpha: 1)
    )

    let cx = size / 2
    let cy = size / 2
    let outer = size * 0.355

    ctx.setFillColor(NSColor.black.withAlphaComponent(0.22).cgColor)
    ctx.fillEllipse(in: CGRect(x: cx - outer - size * 0.012, y: cy - outer - size * 0.028, width: (outer + size * 0.012) * 2, height: (outer + size * 0.012) * 2))

    ctx.saveGState()
    ctx.addEllipse(in: CGRect(x: cx - outer, y: cy - outer, width: outer * 2, height: outer * 2))
    ctx.clip()
    fillGradient(
        ctx,
        rect: CGRect(x: cx - outer, y: cy - outer, width: outer * 2, height: outer * 2),
        colors: [
            NSColor(calibratedRed: 0.90, green: 0.93, blue: 0.74, alpha: 1),
            NSColor(calibratedRed: 0.62, green: 0.74, blue: 0.46, alpha: 1),
            NSColor(calibratedRed: 0.42, green: 0.55, blue: 0.32, alpha: 1)
        ],
        start: CGPoint(x: cx - outer, y: cy + outer),
        end: CGPoint(x: cx + outer, y: cy - outer)
    )
    ctx.restoreGState()

    let inner = outer - size * 0.038
    ctx.setFillColor(NSColor(calibratedRed: 0.05, green: 0.26, blue: 0.13, alpha: 1).cgColor)
    ctx.fillEllipse(in: CGRect(x: cx - inner, y: cy - inner, width: inner * 2, height: inner * 2))

    ctx.saveGState()
    ctx.addEllipse(in: CGRect(x: cx - inner, y: cy - inner, width: inner * 2, height: inner * 2))
    ctx.clip()
    fillRadial(
        ctx,
        center: CGPoint(x: cx - inner * 0.25, y: cy + inner * 0.28),
        radius: inner * 1.15,
        colors: [
            NSColor(calibratedRed: 0.12, green: 0.42, blue: 0.22, alpha: 1),
            NSColor(calibratedRed: 0.04, green: 0.20, blue: 0.10, alpha: 1)
        ]
    )
    ctx.restoreGState()

    ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.22).cgColor)
    ctx.setLineWidth(size * 0.008)
    ctx.strokeEllipse(in: CGRect(x: cx - inner + size * 0.018, y: cy - inner + size * 0.018, width: (inner - size * 0.018) * 2, height: (inner - size * 0.018) * 2))

    let boltR = size * 0.016
    let radius = inner - size * 0.048
    for i in 0..<8 {
        let angle = CGFloat(i) * .pi / 4 + .pi / 8
        let x = cx + cos(angle) * radius
        let y = cy + sin(angle) * radius
        ctx.setFillColor(NSColor.black.withAlphaComponent(0.25).cgColor)
        ctx.fillEllipse(in: CGRect(x: x - boltR, y: y - boltR - size * 0.004, width: boltR * 2, height: boltR * 2))
        ctx.setFillColor(NSColor(calibratedRed: 0.88, green: 0.92, blue: 0.74, alpha: 1).cgColor)
        ctx.fillEllipse(in: CGRect(x: x - boltR, y: y - boltR, width: boltR * 2, height: boltR * 2))
        ctx.setFillColor(NSColor.white.withAlphaComponent(0.45).cgColor)
        ctx.fillEllipse(in: CGRect(x: x - boltR * 0.35, y: y + boltR * 0.05, width: boltR * 0.55, height: boltR * 0.55))
    }

    drawGeometricF(ctx, size: size, color: .white, scale: 0.78)
}

func drawShield(_ ctx: CGContext, size: CGFloat) {
    drawBackground(
        ctx,
        size: size,
        top: NSColor(calibratedRed: 0.14, green: 0.52, blue: 0.26, alpha: 1),
        mid: NSColor(calibratedRed: 0.06, green: 0.30, blue: 0.15, alpha: 1),
        bottom: NSColor(calibratedRed: 0.03, green: 0.16, blue: 0.08, alpha: 1)
    )

    let path = CGMutablePath()
    let left = size * 0.24
    let right = size * 0.76
    let top = size * 0.78
    let bottom = size * 0.18
    path.move(to: CGPoint(x: size * 0.50, y: top))
    path.addLine(to: CGPoint(x: right, y: size * 0.66))
    path.addLine(to: CGPoint(x: right, y: size * 0.42))
    path.addQuadCurve(to: CGPoint(x: size * 0.50, y: bottom), control: CGPoint(x: right, y: size * 0.24))
    path.addQuadCurve(to: CGPoint(x: left, y: size * 0.42), control: CGPoint(x: left, y: size * 0.24))
    path.addLine(to: CGPoint(x: left, y: size * 0.66))
    path.closeSubpath()

    ctx.setShadow(offset: CGSize(width: 0, height: -size * 0.016), blur: size * 0.03, color: NSColor.black.withAlphaComponent(0.28).cgColor)
    ctx.setFillColor(NSColor(calibratedRed: 0.10, green: 0.40, blue: 0.20, alpha: 1).cgColor)
    ctx.addPath(path)
    ctx.fillPath()
    ctx.setShadow(offset: .zero, blur: 0, color: nil)

    ctx.setStrokeColor(NSColor(calibratedRed: 0.86, green: 0.91, blue: 0.70, alpha: 0.95).cgColor)
    ctx.setLineWidth(size * 0.02)
    ctx.addPath(path)
    ctx.strokePath()

    drawGeometricF(ctx, size: size, color: .white, scale: 0.62, offset: CGPoint(x: 0, y: size * 0.01))
}

func drawMonogram(_ ctx: CGContext, size: CGFloat) {
    drawBackground(
        ctx,
        size: size,
        top: NSColor(calibratedRed: 0.24, green: 0.70, blue: 0.36, alpha: 1),
        mid: NSColor(calibratedRed: 0.10, green: 0.44, blue: 0.22, alpha: 1),
        bottom: NSColor(calibratedRed: 0.05, green: 0.24, blue: 0.12, alpha: 1)
    )

    let plate = CGRect(x: size * 0.17, y: size * 0.17, width: size * 0.66, height: size * 0.66)
    ctx.setShadow(offset: CGSize(width: 0, height: -size * 0.014), blur: size * 0.03, color: NSColor.black.withAlphaComponent(0.22).cgColor)
    fillRounded(ctx, rect: plate, radius: size * 0.16, color: NSColor.white.withAlphaComponent(0.12))
    ctx.setShadow(offset: .zero, blur: 0, color: nil)
    ctx.setStrokeColor(NSColor(calibratedRed: 0.86, green: 0.91, blue: 0.70, alpha: 0.7).cgColor)
    ctx.setLineWidth(size * 0.012)
    ctx.addPath(CGPath(roundedRect: plate, cornerWidth: size * 0.16, cornerHeight: size * 0.16, transform: nil))
    ctx.strokePath()

    drawGeometricF(ctx, size: size, color: .white, scale: 0.92)
}

let args = CommandLine.arguments
let option = IconOption(rawValue: args.count > 1 ? args[1] : "vault") ?? .vault
let outDir = args.count > 2 ? args[2] : "Fleeca/Assets.xcassets/AppIcon.appiconset"

let drawer: (CGContext, CGFloat) -> Void
switch option {
case .vault: drawer = drawVault
case .shield: drawer = drawShield
case .monogram: drawer = drawMonogram
}

try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

let sizes: [(String, CGFloat)] = [
    ("AppIcon.png", 1024),
    ("icon-20@2x.png", 40),
    ("icon-20@3x.png", 60),
    ("icon-29@2x.png", 58),
    ("icon-29@3x.png", 87),
    ("icon-40@2x.png", 80),
    ("icon-40@3x.png", 120),
    ("icon-60@2x.png", 120),
    ("icon-60@3x.png", 180)
]

for (name, size) in sizes {
    let image = makeImage(size: size, draw: drawer)
    png(from: image, to: "\(outDir)/\(name)")
}
print("Wrote \(option.rawValue) icons to \(outDir)")
