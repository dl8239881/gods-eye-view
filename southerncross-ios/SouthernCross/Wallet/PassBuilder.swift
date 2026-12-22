import CryptoKit
import Foundation
import UIKit

@MainActor
enum PassBuilder {
    static func buildUnsignedFiles(bank: BankStore) -> [String: Data] {
        let everyday = bank.everyday
        let barcodeMessage = "SCB:\(everyday.bsb):\(everyday.number)"
        let locations: [[String: Any]] = SeedData.geraldtonBranches.prefix(4).map {
            ["latitude": $0.latitude, "longitude": $0.longitude, "relevantText": $0.name]
        }
        let pass: [String: Any] = [
            "formatVersion": 1,
            "passTypeIdentifier": bank.passTypeID,
            "serialNumber": everyday.number,
            "teamIdentifier": bank.teamID,
            "organizationName": "Southern Cross Bank",
            "description": "Southern Cross Card",
            "logoText": "Southern Cross",
            "foregroundColor": "rgb(244, 232, 196)",
            "backgroundColor": "rgb(10, 28, 58)",
            "labelColor": "rgb(212, 175, 86)",
            "locations": locations,
            "barcode": [
                "format": "PKBarcodeFormatQR",
                "message": barcodeMessage,
                "messageEncoding": "iso-8859-1",
                "altText": "\(SCBFormat.bsb(everyday.bsb)) \(everyday.number)"
            ],
            "barcodes": [[
                "format": "PKBarcodeFormatQR",
                "message": barcodeMessage,
                "messageEncoding": "iso-8859-1",
                "altText": "\(SCBFormat.bsb(everyday.bsb)) \(everyday.number)"
            ]],
            "storeCard": [
                "headerFields": [[
                    "key": "balance",
                    "label": "EVERYDAY",
                    "value": SCBFormat.money(everyday.balance)
                ]],
                "primaryFields": [[
                    "key": "holder",
                    "label": "CARDHOLDER",
                    "value": bank.holderName
                ]],
                "secondaryFields": [
                    ["key": "last4", "label": "CARD", "value": "···· \(bank.cardLast4)"],
                    ["key": "expiry", "label": "EXPIRES", "value": bank.cardExpiry]
                ],
                "auxiliaryFields": [[
                    "key": "bsb",
                    "label": "BSB",
                    "value": SCBFormat.bsb(everyday.bsb)
                ]],
                "backFields": [
                    ["key": "account", "label": "Account", "value": "\(SCBFormat.bsb(everyday.bsb))  \(everyday.number)"],
                    ["key": "holderBack", "label": "Cardholder", "value": bank.holderName],
                    ["key": "branch", "label": "Home branch", "value": "Geraldton Marine Terrace"],
                    ["key": "payid", "label": "PayID", "value": "dylan.lang@southerncross.bank"],
                    ["key": "support", "label": "Southern Cross Bank", "value": "southerncross.bank"]
                ]
            ]
        ]
        var files: [String: Data] = [:]
        files["pass.json"] = try? JSONSerialization.data(withJSONObject: pass, options: [.prettyPrinted, .sortedKeys])
        files["icon.png"] = png(size: CGSize(width: 29, height: 29), scale: 1)
        files["icon@2x.png"] = png(size: CGSize(width: 29, height: 29), scale: 2)
        files["icon@3x.png"] = png(size: CGSize(width: 29, height: 29), scale: 3)
        files["logo.png"] = logo(scale: 1)
        files["logo@2x.png"] = logo(scale: 2)
        files["logo@3x.png"] = logo(scale: 3)
        files["strip.png"] = strip(scale: 1)
        files["strip@2x.png"] = strip(scale: 2)
        files["strip@3x.png"] = strip(scale: 3)
        return files.compactMapValues { $0 }
    }

    static func manifest(for files: [String: Data]) -> Data {
        var dict: [String: String] = [:]
        for (name, data) in files {
            dict[name] = Insecure.SHA1.hash(data: data).map { String(format: "%02x", $0) }.joined()
        }
        return (try? JSONSerialization.data(withJSONObject: dict, options: [.sortedKeys])) ?? Data()
    }

    private static func png(size: CGSize, scale: CGFloat) -> Data? {
        let pixel = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: pixel)
        let image = renderer.image { ctx in
            UIColor(red: 0.039, green: 0.110, blue: 0.227, alpha: 1).setFill()
            ctx.fill(CGRect(origin: .zero, size: pixel))
            drawCross(in: CGRect(origin: .zero, size: pixel).insetBy(dx: pixel.width * 0.12, dy: pixel.height * 0.12))
        }
        return image.pngData()
    }

    private static func logo(scale: CGFloat) -> Data? {
        let size = CGSize(width: 160 * scale, height: 50 * scale)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { _ in
            drawCross(in: CGRect(x: 4 * scale, y: 4 * scale, width: 42 * scale, height: 42 * scale))
            let text = "Southern Cross" as NSString
            text.draw(at: CGPoint(x: 52 * scale, y: 14 * scale), withAttributes: [
                .font: UIFont.systemFont(ofSize: 16 * scale, weight: .semibold),
                .foregroundColor: UIColor(red: 0.95, green: 0.90, blue: 0.76, alpha: 1)
            ])
        }
        return image.pngData()
    }

    private static func strip(scale: CGFloat) -> Data? {
        let size = CGSize(width: 375 * scale, height: 123 * scale)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let colors = [
                UIColor(red: 0.086, green: 0.196, blue: 0.365, alpha: 1).cgColor,
                UIColor(red: 0.039, green: 0.110, blue: 0.227, alpha: 1).cgColor,
                UIColor(red: 0.016, green: 0.047, blue: 0.102, alpha: 1).cgColor
            ]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0, 0.55, 1]) {
                ctx.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: size.width, y: size.height), options: [])
            }
            drawCross(in: CGRect(x: size.width - 110 * scale, y: 18 * scale, width: 86 * scale, height: 86 * scale))
        }
        return image.pngData()
    }

    private static func drawCross(in rect: CGRect) {
        let stars: [(CGFloat, CGFloat, CGFloat)] = [
            (0.50, 0.12, 0.16),
            (0.18, 0.46, 0.18),
            (0.84, 0.50, 0.15),
            (0.50, 0.88, 0.20),
            (0.64, 0.64, 0.08)
        ]
        UIColor(red: 0.95, green: 0.84, blue: 0.54, alpha: 1).setFill()
        for star in stars {
            let center = CGPoint(x: rect.minX + rect.width * star.0, y: rect.minY + rect.height * star.1)
            let radius = min(rect.width, rect.height) * star.2
            starPath(center: center, radius: radius).fill()
        }
    }

    private static func starPath(center: CGPoint, radius: CGFloat) -> UIBezierPath {
        let path = UIBezierPath()
        for i in 0..<8 {
            let r = i.isMultiple(of: 2) ? radius : radius * 0.38
            let angle = -CGFloat.pi / 2 + CGFloat(i) * .pi / 4
            let point = CGPoint(x: center.x + r * cos(angle), y: center.y + r * sin(angle))
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.close()
        return path
    }
}
