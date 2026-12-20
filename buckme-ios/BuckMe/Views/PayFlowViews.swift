import SwiftUI

struct PayHubView: View {
    var prefill: PayPrefill?
    @State private var mode: PayPrefill.Mode = .pay

    var body: some View {
        VStack(spacing: 0) {
            Picker("Mode", selection: $mode) {
                Text("Pay Someone").tag(PayPrefill.Mode.pay)
                Text("Request").tag(PayPrefill.Mode.request)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 18)
            .padding(.top, 12)

            if mode == .pay {
                PaySomeoneView(prefillStep: prefill?.mode == .pay ? prefill?.step : nil)
            } else {
                RequestPaymentView(prefillStep: prefill?.mode == .request ? prefill?.step : nil)
            }
        }
        .background(NeonBackground())
        .onAppear {
            if let prefill {
                mode = prefill.mode
            }
        }
        .navigationBarHidden(true)
    }
}

struct PaySomeoneView: View {
    @EnvironmentObject private var store: BuckStore
    var prefillStep: PayPrefill.Step? = nil

    @State private var selected: Contact?
    @State private var amountText = ""
    @State private var note = ""
    @State private var confirming = false
    @State private var success = false
    @State private var error: String?

    var body: some View {
        Group {
            if success, let selected {
                VStack {
                    Spacer()
                    SuccessBurst(
                        title: "Buck 'Em",
                        detail: "\(MoneyFormat.string(parsedAmount)) → \(selected.name)"
                    )
                    Spacer()
                    BuckPrimaryButton(title: "Done") {
                        reset()
                    }
                    .padding(18)
                }
            } else if confirming, let selected {
                confirmView(selected)
            } else if selected != nil {
                amountView
            } else {
                pickerView
            }
        }
        .background(NeonBackground())
        .navigationTitle("Pay Someone")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(false)
        .onAppear(perform: applyPrefill)
        .alert("Can't send", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(error ?? "")
        }
    }

    private var pickerView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ScreenHeader(title: "Pay Someone", subtitle: "Suggested")
                ForEach(store.contacts) { contact in
                    Button {
                        selected = contact
                    } label: {
                        BuckCardSurface {
                            HStack(spacing: 12) {
                                ContactAvatar(name: contact.name)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(contact.name)
                                        .font(BuckTheme.display(20))
                                        .foregroundStyle(BuckTheme.cream)
                                    Text("@\(contact.handle)")
                                        .font(BuckTheme.body(13))
                                        .foregroundStyle(BuckTheme.mute)
                                }
                                Spacer()
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("contact-\(contact.name)")
                }
            }
            .padding(18)
        }
    }

    private var amountView: some View {
        ScrollView {
            VStack(spacing: 16) {
                ScreenHeader(title: "Amount", subtitle: selected.map { "Paying \($0.name)" })
                AmountPad(amountText: $amountText)
                TextField("Note", text: $note)
                    .font(BuckTheme.body(16))
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.06)))
                    .accessibilityIdentifier("pay-note")
                Text("Checking \(MoneyFormat.string(store.checkingBalance))")
                    .font(BuckTheme.body(13))
                    .foregroundStyle(BuckTheme.mute)
                BuckPrimaryButton(title: "Buck 'Em", enabled: parsedAmount > 0) {
                    confirming = true
                }
                BuckGhostButton(title: "Cancel") { reset() }
            }
            .padding(18)
        }
    }

    private func confirmView(_ contact: Contact) -> some View {
        VStack(spacing: 18) {
            Spacer()
            BuckCardSurface(highlighted: true) {
                VStack(spacing: 12) {
                    ContactAvatar(name: contact.name, size: 64)
                    Text("PAY \(contact.name.uppercased())")
                        .font(BuckTheme.display(22))
                        .foregroundStyle(BuckTheme.cream)
                    Text(MoneyFormat.string(parsedAmount))
                        .font(BuckTheme.display(40))
                        .foregroundStyle(BuckTheme.teal)
                    if !note.isEmpty {
                        Text(note)
                            .font(BuckTheme.body(14))
                            .foregroundStyle(BuckTheme.mute)
                    }
                    Text("After: \(MoneyFormat.string(store.checkingBalance - parsedAmount))")
                        .font(BuckTheme.body(13))
                        .foregroundStyle(BuckTheme.mute)
                }
                .frame(maxWidth: .infinity)
            }
            BuckPrimaryButton(title: "Confirm") {
                if store.pay(contact: contact, amount: parsedAmount, note: note) {
                    withAnimation(.spring()) { success = true }
                } else {
                    error = "Not enough in Checking for that amount."
                    confirming = false
                }
            }
            BuckGhostButton(title: "Cancel") { confirming = false }
            Spacer()
        }
        .padding(18)
    }

    private var parsedAmount: Double { Double(amountText) ?? 0 }

    private func reset() {
        selected = nil
        amountText = ""
        note = ""
        confirming = false
        success = false
    }

    private func applyPrefill() {
        guard let prefillStep, selected == nil else { return }
        let contact = store.contacts.first
        switch prefillStep {
        case .pick:
            break
        case .amount:
            selected = contact
            amountText = "25"
            note = "Night ride"
        case .confirm:
            selected = contact
            amountText = "25"
            note = "Night ride"
            confirming = true
        case .success:
            selected = contact
            amountText = "25"
            note = "Night ride"
            success = true
        }
    }
}

struct RequestPaymentView: View {
    @EnvironmentObject private var store: BuckStore
    var prefillStep: PayPrefill.Step? = nil

    @State private var selected: Contact?
    @State private var amountText = ""
    @State private var note = ""
    @State private var success = false

    var body: some View {
        Group {
            if success, let selected {
                VStack {
                    Spacer()
                    SuccessBurst(
                        title: "Request sent",
                        detail: "Asked \(selected.name) for \(MoneyFormat.string(parsedAmount))"
                    )
                    Spacer()
                    BuckPrimaryButton(title: "Done") { reset() }
                        .padding(18)
                }
            } else if selected != nil {
                amountView
            } else {
                pickerView
            }
        }
        .background(NeonBackground())
        .navigationTitle("Request Payment")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(false)
        .onAppear(perform: applyPrefill)
    }

    private var pickerView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ScreenHeader(title: "Request", subtitle: "Pick a contact")
                ForEach(store.contacts) { contact in
                    Button { selected = contact } label: {
                        BuckCardSurface {
                            HStack(spacing: 12) {
                                ContactAvatar(name: contact.name)
                                Text(contact.name)
                                    .font(BuckTheme.display(20))
                                    .foregroundStyle(BuckTheme.cream)
                                Spacer()
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(18)
        }
    }

    private var amountView: some View {
        ScrollView {
            VStack(spacing: 16) {
                ScreenHeader(title: "Request amount", subtitle: selected.map { "From \($0.name)" })
                AmountPad(amountText: $amountText)
                TextField("Note", text: $note)
                    .font(BuckTheme.body(16))
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.06)))
                BuckPrimaryButton(title: "Send Request", enabled: parsedAmount > 0) {
                    if let selected {
                        store.createOutgoingRequest(contact: selected, amount: parsedAmount, note: note)
                        withAnimation { success = true }
                    }
                }
                BuckGhostButton(title: "Cancel") { reset() }
            }
            .padding(18)
        }
    }

    private var parsedAmount: Double { Double(amountText) ?? 0 }

    private func reset() {
        selected = nil
        amountText = ""
        note = ""
        success = false
    }

    private func applyPrefill() {
        guard let prefillStep, selected == nil else { return }
        switch prefillStep {
        case .pick:
            break
        case .amount, .confirm:
            selected = store.contacts.dropFirst().first ?? store.contacts.first
            amountText = "40"
            note = "RydeMe split"
        case .success:
            selected = store.contacts.dropFirst().first ?? store.contacts.first
            amountText = "40"
            note = "RydeMe split"
            success = true
        }
    }
}

struct BuckYourselfView: View {
    @EnvironmentObject private var store: BuckStore
    @State private var amountText = "100"
    @State private var warn = false
    @State private var success = false
    @State private var error: String?

    var body: some View {
        Group {
            if success {
                VStack {
                    Spacer()
                    SuccessBurst(title: "Bucking Complete", detail: "Money successfully moved!")
                    Spacer()
                    BuckPrimaryButton(title: "Done") { success = false; amountText = "100" }
                        .padding(18)
                }
            } else {
                ScrollView {
                    VStack(spacing: 16) {
                        ScreenHeader(title: "Buck Yourself", subtitle: "Checking → Family Savings")
                        AmountPad(amountText: $amountText)
                        BuckCardSurface {
                            VStack(alignment: .leading, spacing: 8) {
                                row("Checking after", MoneyFormat.string(max(store.checkingBalance - parsedAmount, 0)))
                                row("Family Savings", MoneyFormat.string(store.familySavings + parsedAmount))
                                if let next = store.nextGoal {
                                    row("Goal", MoneyFormat.string(next.target, compact: true))
                                }
                            }
                        }
                        BuckPrimaryButton(title: "Buck Yourself", enabled: parsedAmount > 0) {
                            warn = true
                        }
                    }
                    .padding(18)
                }
            }
        }
        .background(NeonBackground())
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(false)
        .alert("Are you sure?", isPresented: $warn) {
            Button("Confirm") {
                if store.buckYourself(amount: parsedAmount) {
                    success = true
                } else {
                    error = "Not enough in Checking."
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You will not be able to withdraw once transferred. Are you sure?")
        }
        .alert("Can't transfer", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(error ?? "")
        }
    }

    private var parsedAmount: Double { Double(amountText) ?? 0 }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label.uppercased())
                .font(BuckTheme.display(13))
                .foregroundStyle(BuckTheme.mute)
            Spacer()
            Text(value)
                .font(BuckTheme.display(16))
                .foregroundStyle(BuckTheme.cream)
        }
    }
}
