import SwiftUI

struct GoalsView: View {
    @EnvironmentObject private var store: BankStore
    @Environment(\.dismiss) private var dismiss
    @State private var editing: SavingsGoal?
    @State private var creating = false
    @State private var moving: GoalMove?

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(store.goals) { goal in
                        goalCard(goal)
                    }
                    Button {
                        creating = true
                    } label: {
                        Label("New goal", systemImage: "plus")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(SCBTheme.navyDeep)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(SCBTheme.goldGradient)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(PressScaleStyle())
                    Button("Round-up history") {
                        store.presentedSheet = .roundUps
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(SCBTheme.gold)
                }
                .padding(20)
            }
            .background(SCBTheme.paper.ignoresSafeArea())
            .navigationTitle("Savings goals")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .sheet(isPresented: $creating) { GoalEditor(goal: nil) }
            .sheet(item: $editing) { goal in GoalEditor(goal: goal) }
            .sheet(item: $moving) { move in GoalMoveView(goalId: move.goalId, deposit: move.deposit) }
            .overlay {
                if let goal = store.celebrationGoal {
                    CelebrationOverlay(goal: goal) {
                        store.celebrationGoal = nil
                    }
                }
            }
        }
    }

    private func goalCard(_ goal: SavingsGoal) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                GoalRing(progress: goal.progress, label: goal.emoji.isEmpty ? nil : goal.emoji, symbol: goal.symbol)
                    .frame(width: 72, height: 72)
                VStack(alignment: .leading, spacing: 4) {
                    Text(goal.name)
                        .font(.system(size: 18, weight: .semibold, design: .serif))
                        .foregroundColor(SCBTheme.ink)
                    Text("\(SCBFormat.money(goal.saved)) of \(SCBFormat.money(goal.target))")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(SCBTheme.muted)
                    if let date = goal.targetDate {
                        Text("Target \(SCBFormat.day.string(from: date))")
                            .font(.system(size: 12))
                            .foregroundColor(SCBTheme.gold)
                    }
                    if goal.roundUpEnabled {
                        Text("Round-ups to $\(Int(goal.roundUpIncrement))")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(SCBTheme.navy)
                    }
                }
                Spacer()
            }
            HStack(spacing: 8) {
                goalButton("Add") { moving = GoalMove(goalId: goal.id, deposit: true) }
                goalButton("Withdraw") { moving = GoalMove(goalId: goal.id, deposit: false) }
                goalButton("Edit") { editing = goal }
            }
        }
        .padding(16)
        .background(SCBTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(SCBTheme.hairline, lineWidth: 1))
        .contextMenu {
            Button("Delete", role: .destructive) { store.deleteGoal(goal.id) }
        }
    }

    private func goalButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(SCBTheme.navyDeep)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(SCBTheme.goldSoft)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

private struct GoalMove: Identifiable {
    var id: String { goalId + (deposit ? "-in" : "-out") }
    var goalId: String
    var deposit: Bool
}

struct GoalRing: View {
    var progress: Double
    var label: String?
    var symbol: String

    var body: some View {
        ZStack {
            Circle().stroke(SCBTheme.goldSoft, lineWidth: 8)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(SCBTheme.gold, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if let label, !label.isEmpty {
                Text(label).font(.system(size: 22))
            } else {
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(SCBTheme.navy)
            }
        }
    }
}

struct GoalEditor: View {
    @EnvironmentObject private var store: BankStore
    @Environment(\.dismiss) private var dismiss
    let goal: SavingsGoal?
    @State private var name = ""
    @State private var emoji = "🏝️"
    @State private var symbol = "star.fill"
    @State private var target = ""
    @State private var hasDate = false
    @State private var date = Date().addingTimeInterval(86400 * 90)
    @State private var roundUp = false
    @State private var increment: Double = 1

    private let emojis = ["🏝️", "🛡️", "🚙", "🏠", "🎓", "💍", "✈️", "🎁"]
    private let symbols = ["airplane", "shield.fill", "car.fill", "house.fill", "graduationcap.fill", "gift.fill", "star.fill"]

    var body: some View {
        NavigationView {
            Form {
                Section("Goal") {
                    TextField("Name", text: $name)
                    TextField("Target amount", text: $target).keyboardType(.decimalPad)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(emojis, id: \.self) { item in
                                Button(item) { emoji = item }
                                    .font(.system(size: 24))
                                    .padding(6)
                                    .background(emoji == item ? SCBTheme.goldSoft : Color.clear)
                                    .clipShape(Circle())
                            }
                        }
                    }
                    Picker("Icon", selection: $symbol) {
                        ForEach(symbols, id: \.self) { Text($0).tag($0) }
                    }
                }
                Section("Date") {
                    Toggle("Target date", isOn: $hasDate)
                    if hasDate {
                        DatePicker("Date", selection: $date, displayedComponents: .date)
                    }
                }
                Section("Round-ups") {
                    Toggle("Round up purchases into this goal", isOn: $roundUp)
                    if roundUp {
                        Picker("Round up to", selection: $increment) {
                            ForEach(RoundUpIncrement.allCases) { Text($0.title).tag($0.rawValue) }
                        }
                    }
                }
                if goal != nil {
                    Section {
                        Button("Delete goal", role: .destructive) {
                            if let goal { store.deleteGoal(goal.id) }
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(goal == nil ? "New goal" : "Edit goal")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || (Double(target) ?? 0) <= 0)
                }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        guard let goal else { return }
        name = goal.name
        emoji = goal.emoji
        symbol = goal.symbol
        target = String(format: "%.2f", goal.target)
        if let targetDate = goal.targetDate {
            hasDate = true
            date = targetDate
        }
        roundUp = goal.roundUpEnabled
        increment = goal.roundUpIncrement
    }

    private func save() {
        let saved = goal?.saved ?? 0
        let item = SavingsGoal(
            id: goal?.id ?? UUID().uuidString,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            target: Double(target) ?? 0,
            saved: saved,
            symbol: symbol,
            emoji: emoji,
            targetDate: hasDate ? date : nil,
            roundUpEnabled: roundUp,
            roundUpIncrement: increment,
            celebrated: goal?.celebrated ?? false
        )
        store.upsertGoal(item)
        SCBHaptics.success()
        dismiss()
    }
}

struct GoalMoveView: View {
    @EnvironmentObject private var store: BankStore
    @Environment(\.dismiss) private var dismiss
    let goalId: String
    let deposit: Bool
    @State private var amount = ""

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                Text(deposit ? "Move from Everyday" : "Move back to Everyday")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(SCBTheme.ink)
                TextField("Amount", text: $amount)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal)
                Button(deposit ? "Add to goal" : "Withdraw") {
                    let value = Double(amount) ?? 0
                    let ok = deposit ? store.moveToGoal(goalId, amount: value) : store.moveFromGoal(goalId, amount: value)
                    if ok {
                        dismiss()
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
                .padding(.horizontal)
                Spacer()
            }
            .padding(.top, 24)
            .navigationTitle(deposit ? "Add money" : "Withdraw")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}

struct RoundUpHistoryView: View {
    @EnvironmentObject private var store: BankStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            Group {
                if store.roundUps.isEmpty {
                    Text("Card and Pay purchases round up into your chosen goal.")
                        .font(.footnote)
                        .foregroundColor(SCBTheme.muted)
                        .padding()
                } else {
                    List(store.roundUps) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.merchant).font(.headline)
                            Text("\(SCBFormat.money(item.purchaseAmount)) rounded to $\(Int(item.increment)) · \(item.goalName)")
                                .font(.caption)
                                .foregroundColor(SCBTheme.muted)
                            Text("+\(SCBFormat.money(item.roundUpAmount)) · \(SCBFormat.dayTime.string(from: item.date))")
                                .font(.caption)
                                .foregroundColor(SCBTheme.gold)
                        }
                    }
                }
            }
            .navigationTitle("Round-ups")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}

struct ConfettiView: View {
    @State private var animate = false
    private let colors: [Color] = [SCBTheme.gold, SCBTheme.goldBright, .white, SCBTheme.navyMid]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<28, id: \.self) { idx in
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(colors[idx % colors.count])
                        .frame(width: 7, height: 11)
                        .rotationEffect(.degrees(animate ? Double(idx * 28) : 0))
                        .offset(
                            x: animate ? CGFloat((idx % 7) - 3) * 28 : 0,
                            y: animate ? geo.size.height * 0.42 : -20
                        )
                        .opacity(animate ? 0 : 1)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeOut(duration: 1.6)) { animate = true }
        }
    }
}

struct CelebrationOverlay: View {
    let goal: SavingsGoal
    var onDone: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            ConfettiView()
            VStack(spacing: 12) {
                Text(goal.emoji.isEmpty ? "★" : goal.emoji).font(.system(size: 42))
                Text("Goal reached")
                    .font(.system(size: 24, weight: .semibold, design: .serif))
                    .foregroundColor(.white)
                Text(goal.name)
                    .foregroundColor(SCBTheme.goldBright)
                Button("Lovely", action: onDone)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(SCBTheme.navyDeep)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 10)
                    .background(SCBTheme.goldGradient)
                    .clipShape(Capsule())
            }
            .padding(24)
            .background(SCBTheme.navy)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
    }
}

struct WidgetGalleryView: View {
    @EnvironmentObject private var store: BankStore
    @EnvironmentObject private var market: MarketStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Home Screen and Lock Screen widgets use the latest Southern Cross snapshot.")
                        .font(.footnote)
                        .foregroundColor(SCBTheme.muted)
                    galleryCard(title: "Small · Balance") {
                        widgetBalance
                    }
                    galleryCard(title: "Medium · Overview") {
                        widgetOverview
                    }
                    galleryCard(title: "Watchlist") {
                        widgetWatchlist
                    }
                    galleryCard(title: "Lock Screen") {
                        HStack(spacing: 16) {
                            GoalRing(progress: store.goals.first?.progress ?? 0, label: store.goals.first?.emoji, symbol: "star.fill")
                                .frame(width: 64, height: 64)
                            VStack(alignment: .leading) {
                                Text("Southern Cross").font(.caption).foregroundColor(SCBTheme.muted)
                                Text(SCBFormat.money(store.everyday.balance)).font(.headline)
                                Text("SCB \(SCBFormat.money(store.everyday.balance))").font(.caption)
                            }
                            Spacer()
                        }
                    }
                }
                .padding(20)
            }
            .background(SCBTheme.paper.ignoresSafeArea())
            .navigationTitle("Widgets")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .onAppear { WidgetBridge.publish(bank: store, market: market) }
        }
    }

    private var widgetBalance: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Southern Cross").font(.system(size: 12, weight: .semibold, design: .serif)).foregroundColor(SCBTheme.goldBright)
            Spacer()
            Text("Everyday").font(.caption).foregroundColor(.white.opacity(0.7))
            Text(SCBFormat.money(store.everyday.balance))
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
        }
        .padding(14)
        .frame(width: 150, height: 150, alignment: .leading)
        .background(SCBTheme.heroGradient)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var widgetOverview: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text(SCBFormat.money(store.everyday.balance)).font(.headline).foregroundColor(.white)
                ForEach(store.transactions.prefix(3)) { entry in
                    HStack {
                        Text(entry.merchant).lineLimit(1)
                        Spacer()
                        Text(SCBFormat.money(entry.amount))
                    }
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.85))
                }
            }
            Spacer()
            if let goal = store.goals.first {
                GoalRing(progress: goal.progress, label: goal.emoji, symbol: goal.symbol)
                    .frame(width: 58, height: 58)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 140)
        .background(SCBTheme.heroGradient)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var widgetWatchlist: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(store.watchlist.prefix(4), id: \.self) { symbol in
                HStack {
                    Text(symbol).font(.caption.weight(.semibold)).foregroundColor(.white)
                    Spacer()
                    Text(market.quotes[symbol].map { SCBFormat.money($0.price, currency: $0.currency) } ?? "…")
                        .font(.caption)
                        .foregroundColor(SCBTheme.goldBright)
                }
            }
        }
        .padding(14)
        .background(SCBTheme.heroGradient)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func galleryCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.system(size: 13, weight: .semibold)).foregroundColor(SCBTheme.muted)
            content()
        }
    }
}
