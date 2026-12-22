import SwiftUI
import UIKit

enum PayMode { case pay, request }

struct PayHubView: View {
    @EnvironmentObject private var store: BankStore

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Pay")
                    .font(.system(size: 28, weight: .semibold, design: .serif))
                    .foregroundColor(SCBTheme.ink)
                HStack(spacing: 10) {
                    hub("Pay anyone", "arrow.up.right") { store.presentedSheet = .pay }
                    hub("Request", "arrow.down.left") { store.presentedSheet = .request }
                }
                HStack(spacing: 10) {
                    hub("Transfer", "arrow.left.arrow.right") { store.presentedSheet = .transfer }
                    hub("Scheduled", "calendar") { store.presentedSheet = .scheduled }
                }
                HStack {
                    Text("Payees")
                        .font(.system(size: 16, weight: .semibold))
                    Spacer()
                    Button("Contacts") {
                        SCBHaptics.tap()
                        store.presentedSheet = .contacts
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(SCBTheme.gold)
                }
                if !store.inbox.filter(\.isPendingOutgoing).isEmpty {
                    pendingRequests
                }
                GlassCard(padding: 8) {
                    VStack(spacing: 0) {
                        ForEach(store.payees) { payee in
                            HStack(spacing: 12) {
                                payeeAvatar(payee)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(payee.name).font(.system(size: 15, weight: .semibold)).foregroundColor(SCBTheme.ink)
                                    Text(payee.payId.isEmpty ? payee.phone : "PayID \(payee.payId)")
                                        .font(.system(size: 12)).foregroundColor(SCBTheme.muted)
                                }
                                Spacer()
                            }
                            .padding(.vertical, 8)
                            .padding(.horizontal, 8)
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(SCBTheme.paper.ignoresSafeArea())
    }

    private var pendingRequests: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Pending requests")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(SCBTheme.ink)
            GlassCard(padding: 10) {
                VStack(spacing: 8) {
                    ForEach(store.inbox.filter(\.isPendingOutgoing)) { item in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name).font(.system(size: 14, weight: .semibold)).foregroundColor(SCBTheme.ink)
                                Text(SCBFormat.money(item.amount)).font(.caption).foregroundColor(SCBTheme.muted)
                            }
                            Spacer()
                            RequestCountdown(acceptAt: item.acceptAt)
                        }
                    }
                }
            }
        }
    }

    private func hub(_ title: String, _ symbol: String, _ action: @escaping () -> Void) -> some View {
        Button {
            SCBHaptics.tap()
            action()
        } label: {
            HStack {
                Image(systemName: symbol)
                Text(title).font(.system(size: 14, weight: .semibold))
                Spacer()
            }
            .foregroundColor(SCBTheme.ink)
            .padding(14)
            .background(SCBTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(PressScaleStyle())
    }
}

struct PayFlowView: View {
    @EnvironmentObject private var store: BankStore
    @Environment(\.dismiss) private var dismiss
    let mode: PayMode
    @State private var selected: Payee?
    @State private var digits = ""
    @State private var note = ""
    @State private var done = false
    @State private var error: String?

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                if done {
                    Spacer()
                    SuccessCheck()
                    Text(mode == .pay ? "Payment sent" : "Request sent")
                        .font(.system(size: 22, weight: .semibold, design: .serif))
                    Spacer()
                    Button("Done") { dismiss() }
                        .font(.system(size: 16, weight: .semibold))
                        .padding(.bottom, 20)
                } else if selected == nil {
                    List(store.payees) { payee in
                        Button {
                            SCBHaptics.select()
                            selected = payee
                        } label: {
                            HStack {
                                payeeAvatar(payee)
                                VStack(alignment: .leading) {
                                    Text(payee.name).foregroundColor(SCBTheme.ink)
                                    Text(payee.payId).font(.caption).foregroundColor(SCBTheme.muted)
                                }
                            }
                        }
                    }
                } else {
                    Text(selected?.name ?? "")
                        .font(.system(size: 16, weight: .semibold))
                    Text(SCBFormat.money(Double(digits) ?? 0))
                        .font(.system(size: 40, weight: .bold, design: .rounded).monospacedDigit())
                    TextField("Note", text: $note)
                        .textFieldStyle(.roundedBorder)
                        .padding(.horizontal)
                    AmountPad(digits: $digits)
                        .padding(.horizontal)
                    if let error { Text(error).foregroundColor(SCBTheme.loss).font(.footnote) }
                    Button(mode == .pay ? "Pay now" : "Send request") {
                        submit()
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(SCBTheme.navyDeep)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(SCBTheme.goldGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal)
                    .padding(.bottom, 12)
                }
            }
            .navigationTitle(mode == .pay ? "Pay anyone" : "Request money")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Contacts") { store.presentedSheet = .contacts }
                }
            }
        }
    }

    private func submit() {
        guard let selected else { return }
        let amount = Double(digits) ?? 0
        if mode == .pay {
            if store.pay(from: "everyday", to: selected, amount: amount, note: note) {
                done = true
            } else {
                error = "Check the amount and Everyday balance."
                SCBHaptics.error()
            }
        } else {
            store.requestMoney(from: selected, amount: amount, note: note)
            done = true
        }
    }
}

struct TransferView: View {
    @EnvironmentObject private var store: BankStore
    @Environment(\.dismiss) private var dismiss
    @State private var from = "everyday"
    @State private var to = "savings"
    @State private var digits = ""
    @State private var done = false

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                if done {
                    Spacer(); SuccessCheck(); Text("Transfer complete").font(.title2); Spacer()
                    Button("Done") { dismiss() }.padding(.bottom, 20)
                } else {
                    Picker("From", selection: $from) {
                        ForEach(store.accounts) { Text($0.name).tag($0.id) }
                    }
                    Picker("To", selection: $to) {
                        ForEach(store.accounts) { Text($0.name).tag($0.id) }
                    }
                    Text(SCBFormat.money(Double(digits) ?? 0))
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                    AmountPad(digits: $digits).padding(.horizontal)
                    Button("Transfer") {
                        if store.transfer(from: from, to: to, amount: Double(digits) ?? 0) {
                            done = true
                        } else {
                            SCBHaptics.error()
                        }
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(SCBTheme.navyDeep)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(SCBTheme.goldGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding()
                }
            }
            .navigationTitle("Transfer")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}

struct InboxView: View {
    @EnvironmentObject private var store: BankStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List(store.inbox) { item in
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.name).font(.headline)
                    Text("\(SCBFormat.money(item.amount)) · \(item.note)").font(.subheadline).foregroundColor(SCBTheme.muted)
                    if item.kind == .incomingRequest {
                        Button("Pay request") {
                            store.acceptRequest(item)
                        }
                        .font(.system(size: 13, weight: .semibold))
                    } else if item.isPendingOutgoing {
                        RequestCountdown(acceptAt: item.acceptAt)
                    } else if item.kind == .outgoingRequest && item.settled {
                        Text("Paid").font(.caption.weight(.semibold)).foregroundColor(SCBTheme.gain)
                    }
                }
            }
            .navigationTitle("Inbox")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}

struct ScheduledView: View {
    @EnvironmentObject private var store: BankStore
    @Environment(\.dismiss) private var dismiss
    @State private var payee = ""
    @State private var amount = ""

    var body: some View {
        NavigationView {
            List {
                ForEach(store.scheduled) { item in
                    VStack(alignment: .leading) {
                        Text(item.payeeName).font(.headline)
                        Text("\(SCBFormat.money(item.amount)) · \(item.cadence) · \(SCBFormat.day.string(from: item.nextDate))")
                            .font(.caption).foregroundColor(SCBTheme.muted)
                    }
                }
                Section("New payment") {
                    TextField("Payee", text: $payee)
                    TextField("Amount", text: $amount).keyboardType(.decimalPad)
                    Button("Schedule monthly") {
                        store.addScheduled(payee: payee, amount: Double(amount) ?? 0, cadence: "Monthly", date: Date().addingTimeInterval(86400 * 14))
                        payee = ""; amount = ""
                        SCBHaptics.success()
                    }
                }
            }
            .navigationTitle("Scheduled")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}

struct RequestCountdown: View {
    let acceptAt: Date?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            Text(label(now: context.date))
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(SCBTheme.gold)
        }
    }

    private func label(now: Date) -> String {
        guard let acceptAt else { return "Pending" }
        let remaining = Int(acceptAt.timeIntervalSince(now).rounded(.up))
        if remaining <= 0 { return "Settling…" }
        let minutes = remaining / 60
        let seconds = remaining % 60
        return String(format: "Pays in %d:%02d", minutes, seconds)
    }
}

func payeeAvatar(_ payee: Payee) -> some View {
    Group {
        if let data = payee.thumbnail, let image = UIImage(data: data) {
            Image(uiImage: image).resizable().scaledToFill()
        } else {
            Text(String(payee.name.prefix(1)))
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(SCBTheme.navy)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(SCBTheme.goldSoft)
        }
    }
    .frame(width: 36, height: 36)
    .clipShape(Circle())
}
