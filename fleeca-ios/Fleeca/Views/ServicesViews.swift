import SwiftUI

struct ServicesView: View {
    @EnvironmentObject private var store: FleecaStore

    var body: some View {
        SheetChrome(title: "Fleeca", onClose: { store.presentedSheet = nil }) {
            List {
                Button("Book an advisor") { store.presentedSheet = .advisor }
                Button("Safe deposit boxes") { store.presentedSheet = .boxes }
                Button("The Fleeca Card") { store.presentedSheet = .credit }
                Button("Request money") { store.presentedSheet = .request }
                Button("Account holder and contacts") { store.presentedSheet = .settings }
            }
            .scrollContentBackground(.hidden)
        }
    }
}

struct AdvisorView: View {
    @EnvironmentObject private var store: FleecaStore
    @State private var pickedBranch: String?
    @State private var confirmed = false

    private let slots = [
        ("Ocean Beach", "Today · 14:00"),
        ("Vickery Drive", "Today · 16:30")
    ]

    var body: some View {
        SheetChrome(title: "Advisor", onClose: { store.presentedSheet = nil }) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Sit down with someone who understands your money better than you would like.")
                    .font(.system(size: 15))
                    .foregroundColor(FleecaTheme.ink.opacity(0.65))
                Text("First fifteen minutes free. Book in two taps.")
                    .font(.system(size: 13))
                    .foregroundColor(FleecaTheme.fleeca)

                if let booking = store.advisorBooking, confirmed || store.advisorBooking != nil {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("You're booked.")
                            .font(.system(size: 20, weight: .bold))
                        Text("\(booking.branch) · \(booking.slot)")
                            .foregroundColor(FleecaTheme.ink.opacity(0.6))
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(FleecaTheme.mintSoft)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }

                ForEach(slots, id: \.0) { slot in
                    Button {
                        if pickedBranch == nil {
                            pickedBranch = slot.0
                        } else {
                            store.bookAdvisor(branch: slot.0, slot: slot.1)
                            confirmed = true
                        }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(slot.0)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(FleecaTheme.ink)
                                Text(pickedBranch == nil ? "Tap to choose this branch" : slot.1)
                                    .font(.system(size: 13))
                                    .foregroundColor(FleecaTheme.ink.opacity(0.5))
                            }
                            Spacer()
                            Text(pickedBranch == slot.0 ? "Tap again" : "")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(FleecaTheme.fleeca)
                        }
                        .padding(14)
                        .background(FleecaTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
            .padding(20)
        }
    }
}

struct SafeDepositView: View {
    @EnvironmentObject private var store: FleecaStore

    var body: some View {
        SheetChrome(title: "Safe deposit", onClose: { store.presentedSheet = nil }) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Steel, numbered and under the branch.")
                    .foregroundColor(FleecaTheme.ink.opacity(0.65))
                VStack(alignment: .leading, spacing: 8) {
                    Text("Box 167")
                        .font(.system(size: 28, weight: .heavy))
                    Text("Available again, at a discount.")
                        .foregroundColor(FleecaTheme.ink.opacity(0.55))
                    Text("$167.00 per year")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(FleecaTheme.fleeca)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(FleecaTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                if store.rentedBox == "167" {
                    Text("Box 167 is yours. Access during branch hours.")
                        .foregroundColor(FleecaTheme.vault)
                } else {
                    PrimaryButton(title: "Rent box 167") {
                        store.rentBox167()
                    }
                }
                Spacer()
            }
            .padding(20)
        }
    }
}

struct CreditCardView: View {
    @EnvironmentObject private var store: FleecaStore

    var body: some View {
        SheetChrome(title: "The Fleeca Card", onClose: { store.presentedSheet = nil }) {
            VStack(alignment: .leading, spacing: 16) {
                Text("The high-interest loan that keeps on giving. Accepted at every bar on Ocean Drive and most of Algonquin.")
                    .foregroundColor(FleecaTheme.ink.opacity(0.7))
                Text("APR available on request. Requests are processed in four to six weeks.")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(FleecaTheme.ink)

                if store.creditRequest != nil {
                    Text("Request received. We will write back in four to six weeks.")
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(FleecaTheme.mintSoft)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                } else {
                    PrimaryButton(title: "Request APR") {
                        store.requestCredit()
                    }
                    Text("Request fee $1.00")
                        .font(.system(size: 13))
                        .foregroundColor(FleecaTheme.bronze)
                }
                Spacer()
            }
            .padding(20)
        }
    }
}
