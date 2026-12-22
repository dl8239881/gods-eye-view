import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var store: BankStore
    @EnvironmentObject private var lock: LockController
    @State private var page = 0

    private let pages: [(String, String, String)] = [
        ("sparkles", "A quieter kind of banking", "Everyday, Bonus Saver and credit in one navy-and-gold home."),
        ("person.crop.circle.badge.plus", "Pay anyone with PayID", "Import contacts, send by mobile or email, and keep requests in your inbox."),
        ("chart.line.uptrend.xyaxis", "Invest from Everyday", "Watch ASX and US markets, then buy and sell with live prices."),
        ("faceid", "Locked when you leave", "Face ID and your PIN keep balances private in the app switcher.")
    ]

    var body: some View {
        ZStack {
            SCBTheme.paper.ignoresSafeArea()
            VStack(spacing: 24) {
                HStack {
                    SCBMark(size: 36)
                    Text("Southern Cross")
                        .font(.system(size: 18, weight: .semibold, design: .serif))
                        .foregroundColor(SCBTheme.ink)
                    Spacer()
                }
                .padding(.horizontal, 24)
                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { idx in
                        VStack(spacing: 18) {
                            Image(systemName: pages[idx].0)
                                .font(.system(size: 42, weight: .semibold))
                                .foregroundColor(SCBTheme.gold)
                                .frame(width: 88, height: 88)
                                .background(SCBTheme.goldSoft)
                                .clipShape(Circle())
                            Text(pages[idx].1)
                                .font(.system(size: 26, weight: .semibold, design: .serif))
                                .multilineTextAlignment(.center)
                                .foregroundColor(SCBTheme.ink)
                            Text(pages[idx].2)
                                .font(.system(size: 15))
                                .multilineTextAlignment(.center)
                                .foregroundColor(SCBTheme.muted)
                                .padding(.horizontal, 28)
                        }
                        .tag(idx)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                Button {
                    SCBHaptics.press()
                    if page < pages.count - 1 {
                        page += 1
                    } else {
                        store.hasCompletedOnboarding = true
                        store.persist()
                        store.requestNotificationPermission()
                        if lock.biometricsAvailable {
                            lock.setFaceIDEnabled(true)
                        }
                    }
                } label: {
                    Text(page < pages.count - 1 ? "Continue" : "Enter Southern Cross")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(SCBTheme.navyDeep)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(SCBTheme.goldGradient)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(PressScaleStyle())
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .padding(.top, 16)
        }
    }
}
