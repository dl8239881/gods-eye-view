import SwiftUI

struct PerksView: View {
    @EnvironmentObject private var store: BuckStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ScreenHeader(title: "Perks", subtitle: "Discounts for loyal BuckMe members")
                ForEach(store.perks()) { perk in
                    BuckCardSurface(highlighted: perk.unlocked) {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: perk.symbol)
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(perk.unlocked ? BuckTheme.teal : BuckTheme.mute)
                                .frame(width: 32)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(perk.title.uppercased())
                                    .font(BuckTheme.display(18))
                                    .foregroundStyle(BuckTheme.cream)
                                Text(perk.detail)
                                    .font(BuckTheme.body(13))
                                    .foregroundStyle(BuckTheme.mute)
                                Text(perk.unlocked ? "ACTIVE" : "LOCKED")
                                    .font(BuckTheme.display(12))
                                    .foregroundStyle(perk.unlocked ? BuckTheme.success : BuckTheme.gold)
                            }
                            Spacer()
                        }
                    }
                }

                if store.accountTierName == "Checking" {
                    BuckGhostButton(title: "Upgrade to Silver Checking") {
                        BuckHaptics.success()
                        store.unlockSilverForShow()
                    }
                }
            }
            .padding(18)
        }
        .background(NeonBackground())
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(false)
    }
}
