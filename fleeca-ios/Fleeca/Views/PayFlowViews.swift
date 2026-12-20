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
            VStack(spacing: 0) {
                if done {
                    success
                        .padding(20)
                    Spacer()
                } else {
                    form
                }
            }
        }
    }

    private var form: some View {
        VStack(spacing: 16) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    if mode == .pay {
                        ForEach(merchants, id: \.self) { name in
                            chip(title: name, selected: merchant == name) {
                                merchant = name
                            }
                        }
                    } else {
                        ForEach(store.contacts) { contact in
                            chip(title: contact.name, selected: selectedContact?.id == contact.id) {
                                selectedContact = contact
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
            }
            .padding(.top, 8)

            VStack(spacing: 6) {
                Text(recipientLabel)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(FleecaTheme.muted)
                Text(displayAmount)
                    .font(.system(size: 48, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundColor(FleecaTheme.ink)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Text(mode.feeCopy)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(FleecaTheme.bronze)
            }
            .padding(.top, 4)

            AmountKeypad(text: $amountText)
                .padding(.horizontal, 20)

            PrimaryButton(title: mode.title, enabled: canSubmit) {
                submit()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
    }

    private func chip(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            FleecaHaptics.select()
            action()
        } label: {
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(selected ? .white : FleecaTheme.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(selected ? FleecaTheme.fleeca : FleecaTheme.surface)
                .clipShape(Capsule())
                .shadow(color: Color.black.opacity(selected ? 0.08 : 0.04), radius: 8, y: 3)
        }
        .buttonStyle(PressScaleStyle())
    }

    private var success: some View {
        VStack(spacing: 14) {
            SuccessCheckmark()
            Text(successTitle)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(FleecaTheme.ink)
            Text(mode.feeCopy)
                .foregroundColor(FleecaTheme.muted)
            PrimaryButton(title: "Done") {
                store.presentedSheet = nil
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    private var displayAmount: String {
        let value = amount
        return FleecaFormat.usd(value)
    }

    private var recipientLabel: String {
        switch mode {
        case .pay: return merchant
        case .send: return selectedContact.map { "To \($0.name)" } ?? "Choose a contact"
        case .request: return selectedContact.map { "From \($0.name)" } ?? "Choose a contact"
        }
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
