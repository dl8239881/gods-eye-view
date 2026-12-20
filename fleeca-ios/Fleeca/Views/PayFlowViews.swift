import SwiftUI

enum PayMode {
    case pay, send, request

    var title: String {
        switch self {
        case .pay: return "Pay"
        case .send: return "Send"
        case .request: return "Request"
        }
    }

    var feeCopy: String {
        switch self {
        case .pay: return "Payment fee $0.35"
        case .send: return "Transfer fee $0.45"
        case .request: return "Request fee $0.20"
        }
    }
}

struct PayFlowView: View {
    @EnvironmentObject private var store: FleecaStore
    let mode: PayMode

    @State private var selectedContact: Contact?
    @State private var merchant = "Sprunk"
    @State private var amountText = "12.00"
    @State private var done = false

    private let merchants = ["Sprunk", "Vice Beach Rentals", "Ocean Drive ATM", "Fleeca Field", "Bean Machine"]

    var body: some View {
        SheetChrome(title: mode.title, onClose: { store.presentedSheet = nil }) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if done {
                        success
                    } else {
                        form
                    }
                }
                .padding(20)
            }
        }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(mode == .pay ? "Pay a merchant" : "Choose a contact")
                .font(.system(size: 14))
                .foregroundColor(FleecaTheme.ink.opacity(0.55))

            if mode == .pay {
                ForEach(merchants, id: \.self) { name in
                    Button {
                        FleecaHaptics.select()
                        merchant = name
                    } label: {
                        HStack {
                            Text(name)
                                .foregroundColor(FleecaTheme.ink)
                            Spacer()
                            if merchant == name {
                                Image(systemName: "checkmark")
                                    .foregroundColor(FleecaTheme.fleeca)
                            }
                        }
                        .padding(12)
                        .background(merchant == name ? FleecaTheme.mintSoft : Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            } else {
                ForEach(store.contacts) { contact in
                    Button {
                        FleecaHaptics.select()
                        selectedContact = contact
                    } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle().fill(FleecaTheme.mintSoft).frame(width: 36, height: 36)
                                Text(contact.initials)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(FleecaTheme.fleeca)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(contact.name)
                                    .foregroundColor(FleecaTheme.ink)
                                Text("@\(contact.handle)")
                                    .font(.system(size: 12))
                                    .foregroundColor(FleecaTheme.ink.opacity(0.45))
                            }
                            Spacer()
                            if selectedContact?.id == contact.id {
                                Image(systemName: "checkmark")
                                    .foregroundColor(FleecaTheme.fleeca)
                            }
                        }
                        .padding(10)
                        .background(selectedContact?.id == contact.id ? FleecaTheme.mintSoft : Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            Text("Amount")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(FleecaTheme.ink.opacity(0.5))
            TextField("0.00", text: $amountText)
                .keyboardType(.decimalPad)
                .font(.system(size: 28, weight: .bold).monospacedDigit())
                .padding()
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            Text(mode.feeCopy)
                .font(.system(size: 13))
                .foregroundColor(FleecaTheme.bronze)

            PrimaryButton(title: mode.title, enabled: canSubmit) {
                submit()
            }
        }
    }

    private var success: some View {
        VStack(spacing: 14) {
            SuccessCheckmark()
            Text(successTitle)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(FleecaTheme.ink)
            Text(mode.feeCopy)
                .foregroundColor(FleecaTheme.ink.opacity(0.55))
            PrimaryButton(title: "Done") {
                store.presentedSheet = nil
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    private var amount: Double {
        Double(amountText.replacingOccurrences(of: ",", with: "")) ?? 0
    }

    private var canSubmit: Bool {
        amount > 0 && (mode == .pay || selectedContact != nil)
    }

    private var successTitle: String {
        switch mode {
        case .pay: return "Paid \(merchant)"
        case .send: return "Sent to \(selectedContact?.name ?? "")"
        case .request: return "Requested from \(selectedContact?.name ?? "")"
        }
    }

    private func submit() {
        switch mode {
        case .pay:
            store.payMerchant(name: merchant, amount: amount)
        case .send:
            if let contact = selectedContact {
                store.sendMoney(to: contact, amount: amount)
            }
        case .request:
            if let contact = selectedContact {
                store.requestMoney(from: contact, amount: amount)
            }
        }
        if canSubmit {
            done = true
        } else {
            FleecaHaptics.error()
        }
    }
}
