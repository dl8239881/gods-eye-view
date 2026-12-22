import Foundation
import PassKit
import SwiftUI
import UIKit
import UniformTypeIdentifiers

@MainActor
final class WalletPassController: ObservableObject {
    static let shared = WalletPassController()

    @Published var hasCertificate = false
    @Published var statusMessage: String?
    @Published var pendingPass: PKPass?
    @Published var showAddPass = false

    private let p12Account = "wallet.p12"
    private let p12PasswordAccount = "wallet.p12.password"

    init() {
        hasCertificate = KeychainStore.get(account: p12Account) != nil
    }

    func importCertificate(url: URL, password: String) throws {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        let data = try Data(contentsOf: url)
        _ = try PKCS7Signer.importIdentity(p12: data, password: password)
        KeychainStore.set(data, account: p12Account)
        KeychainStore.setString(password, account: p12PasswordAccount)
        hasCertificate = true
        statusMessage = "Pass Type ID certificate saved."
    }

    func clearCertificate() {
        KeychainStore.delete(account: p12Account)
        KeychainStore.delete(account: p12PasswordAccount)
        hasCertificate = false
        statusMessage = "Certificate removed."
    }

    func addToWallet(bank: BankStore) {
        guard PKAddPassesViewController.canAddPasses() else {
            statusMessage = "Apple Wallet is not available on this device."
            return
        }
        guard hasCertificate,
              let p12 = KeychainStore.get(account: p12Account),
              let password = KeychainStore.string(account: p12PasswordAccount) else {
            bank.presentedSheet = .wallet
            return
        }
        guard !bank.passTypeID.isEmpty, !bank.teamID.isEmpty else {
            statusMessage = "Enter your Pass Type ID and Team ID in Apple Wallet pass settings."
            bank.presentedSheet = .wallet
            return
        }
        do {
            let passData = try signedPass(bank: bank, p12: p12, password: password)
            let pass = try PKPass(data: passData)
            pendingPass = pass
            showAddPass = true
            statusMessage = nil
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func signedPass(bank: BankStore, p12: Data, password: String) throws -> Data {
        var files = PassBuilder.buildUnsignedFiles(bank: bank)
        let manifest = PassBuilder.manifest(for: files)
        files["manifest.json"] = manifest
        let identity = try PKCS7Signer.importIdentity(p12: p12, password: password)
        guard let wwdrURL = Bundle.main.url(forResource: "AppleWWDRCAG4", withExtension: "cer"),
              let wwdr = try? Data(contentsOf: wwdrURL) else {
            throw PKCS7Error.certificateMissing
        }
        let signature = try PKCS7Signer.sign(manifest: manifest, identity: identity.0, certificateDER: identity.2, wwdrDER: wwdr)
        files["signature"] = signature
        return ZipStore.archive(files: files)
    }
}

struct AddPassSheet: UIViewControllerRepresentable {
    let pass: PKPass
    var onFinish: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    func makeUIViewController(context: Context) -> UIViewController {
        if let controller = PKAddPassesViewController(pass: pass) {
            controller.delegate = context.coordinator
            return controller
        }
        return UIViewController()
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}

    final class Coordinator: NSObject, PKAddPassesViewControllerDelegate {
        let onFinish: () -> Void
        init(onFinish: @escaping () -> Void) { self.onFinish = onFinish }
        func addPassesViewControllerDidFinish(_ controller: PKAddPassesViewController) {
            onFinish()
        }
    }
}

struct AddPassButton: UIViewRepresentable {
    var action: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(action: action) }

    func makeUIView(context: Context) -> PKAddPassButton {
        let button = PKAddPassButton(addPassButtonStyle: .black)
        button.addTarget(context.coordinator, action: #selector(Coordinator.tapped), for: .touchUpInside)
        return button
    }

    func updateUIView(_ uiView: PKAddPassButton, context: Context) {
        context.coordinator.action = action
    }

    final class Coordinator: NSObject {
        var action: () -> Void
        init(action: @escaping () -> Void) { self.action = action }
        @objc func tapped() { action() }
    }
}

struct P12Picker: UIViewControllerRepresentable {
    var onPick: (URL) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [UTType(filenameExtension: "p12") ?? .data, .data], asCopy: true)
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: (URL) -> Void
        init(onPick: @escaping (URL) -> Void) { self.onPick = onPick }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            if let url = urls.first { onPick(url) }
        }
    }
}
