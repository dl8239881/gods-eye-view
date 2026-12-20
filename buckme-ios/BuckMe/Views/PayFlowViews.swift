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
                payGroup("People", store.peopleContacts)
                payGroup("Businesses", store.businessContacts)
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
                    .background(RoundedRectangle(cornerRadius: 12).fill(BuckTheme.lavender))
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
                    ContactAvatar(contact: contact, size: 64)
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
                    withAnimation(BuckMotion.spring) { success = true }
                } else {
                    BuckHaptics.error()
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

    private func payGroup(_ title: String, _ contacts: [Contact]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(BuckTheme.display(13))
                .foregroundStyle(BuckTheme.mute)
            ForEach(contacts) { contact in
                Button {
                    selected = contact
                } label: {
                    BuckCardSurface {
                        HStack(spacing: 12) {
                            ContactAvatar(contact: contact)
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
                ForEach(store.peopleContacts) { contact in
                    Button { selected = contact } label: {
                        BuckCardSurface {
                            HStack(spacing: 12) {
                                ContactAvatar(contact: contact)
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
                    .background(RoundedRectangle(cornerRadius: 12).fill(BuckTheme.lavender))
                BuckPrimaryButton(title: "Send Request", enabled: parsedAmount > 0) {
                    if let selected {
                        store.createOutgoingRequest(contact: selected, amount: parsedAmount, note: note)
                        withAnimation(BuckMotion.spring) { success = true }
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
    @Environment(\.dismiss) private var dismiss
    @State private var amount: Double = 4800
    @State private var warn = false
    @State private var success = false
    @State private var error: String?
    @State private var showPad = false

    var body: some View {
        VStack(spacing: 0) {
            IFruitHeader(title: "Amount", onBack: { dismiss() })
            if success {
                Spacer()
                SuccessBurst(title: "Bucking Complete", detail: "Money successfully moved!")
                Spacer()
                BuckPrimaryButton(title: "Done") { dismiss() }
                    .padding(18)
            } else {
                ScrollView {
                    VStack(spacing: 14) {
                        amountCard
                        accountCard(
                            icon: "creditcard.fill",
                            title: "Checking Account",
                            value: MoneyFormat.whole(max(store.checkingBalance - amount, 0))
                        )
                        savingsPreview
                        BuckPrimaryButton(title: "Buck Yourself", enabled: amount > 0 && amount <= store.checkingBalance) {
                            warn = true
                        }
                        BuckGhostButton(title: "Cancel") { dismiss() }
                    }
                    .padding(16)
                }
            }
        }
        .background(BuckTheme.lavender)
        .navigationBarHidden(true)
        .onAppear {
            amount = min(4800, max(store.checkingBalance, 0))
            if store.checkingBalance >= 4800 { amount = 4800 }
            else { amount = store.checkingBalance }
        }
        .alert("Are you sure?", isPresented: $warn) {
            Button("Confirm") {
                if store.buckYourself(amount: amount) {
                    success = true
                } else {
                    BuckHaptics.error()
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
        .sheet(isPresented: $showPad) {
            VStack {
                AmountPad(amountText: Binding(
                    get: { amount == 0 ? "" : String(format: amount.rounded() == amount ? "%.0f" : "%.2f", amount) },
                    set: { amount = Double($0) ?? 0 }
                ))
                BuckPrimaryButton(title: "Done") { showPad = false }
            }
            .padding(18)
            .background(BuckTheme.lavender)
        }
    }

    private var amountCard: some View {
        VStack(spacing: 12) {
            Button { showPad = true } label: {
                Text(MoneyFormat.whole(amount))
                    .font(BuckTheme.display(44, weight: .bold))
                    .foregroundStyle(BuckTheme.purple)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
            }
            .buttonStyle(.plain)
            HStack {
                Button {
                    amount = max(0, amount - 100)
                } label: {
                    Image(systemName: "chevron.left")
                        .foregroundStyle(BuckTheme.mute)
                }
                Spacer()
                Button {
                    BuckHaptics.tap()
                    amount = store.checkingBalance
                } label: {
                    Text("Maximum")
                        .font(BuckTheme.body(15, weight: .semibold))
                        .foregroundStyle(BuckTheme.purple)
                }
                .buttonStyle(.plain)
                Spacer()
                Button {
                    amount = min(store.checkingBalance, amount + 100)
                } label: {
                    Image(systemName: "chevron.right")
                        .foregroundStyle(BuckTheme.mute)
                }
            }
            .padding(.horizontal, 8)
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(cardBackground)
    }

    private func accountCard(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 6).fill(BuckTheme.purple).frame(width: 28, height: 22)
                Image(systemName: icon).font(.system(size: 11, weight: .bold)).foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(BuckTheme.body(14, weight: .semibold))
                    .foregroundStyle(BuckTheme.mute)
                Text(value)
                    .font(BuckTheme.display(20, weight: .bold))
                    .foregroundStyle(BuckTheme.cream)
            }
            Spacer()
        }
        .padding(14)
        .background(cardBackground)
    }

    private var savingsPreview: some View {
        let after = store.familySavings + amount
        let goal = store.nextGoal?.target ?? 5_000
        let progress = min(after / max(goal, 1), 1)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6).fill(BuckTheme.lavenderDeep).frame(width: 28, height: 22)
                    Image(systemName: "banknote.fill").font(.system(size: 11, weight: .bold)).foregroundStyle(BuckTheme.purple)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Family Savings")
                        .font(BuckTheme.body(14, weight: .semibold))
                        .foregroundStyle(BuckTheme.mute)
                    Text(MoneyFormat.whole(after))
                        .font(BuckTheme.display(20, weight: .bold))
                        .foregroundStyle(BuckTheme.cream)
                }
                Spacer()
            }
            HStack(spacing: 6) {
                Image(systemName: after >= goal ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(BuckTheme.purple)
                Text(goalChip(goal))
                    .font(BuckTheme.body(13, weight: .semibold))
                    .foregroundStyle(BuckTheme.purple)
            }
            LimitBar(progress: progress, pending: false)
        }
        .padding(14)
        .background(cardBackground)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(BuckTheme.cardBorder, lineWidth: 1.2)
            )
    }

    private func goalChip(_ goal: Double) -> String {
        if goal >= 1_000_000 { return "Goal $\(Int(goal / 1_000_000))M" }
        if goal >= 1_000 { return "Goal $\(Int(goal / 1_000))K" }
        return "Goal \(MoneyFormat.whole(goal))"
    }
}
