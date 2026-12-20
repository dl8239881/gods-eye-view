# Fleeca (iOS)

Standalone SwiftUI banking app styled after Fleeca's green brand: Everything, at a price. Est. 1899, now in Vice City. Cosmetic only: fake balances, no real banking, no network, no accounts, no server, and no API keys.

Artwork, the EE mark, and the debit card are original.

## Features

- Home: Free Money Checking ··4471, available balance, fees pending, Pay, today's transactions
- Debit card with freeze ($1.50) and unfreeze ($2.50), contactless, online payments, adjustable spending limit (unlimited by default), $25 replacement
- Tilt-reactive sheen and flip to the back
- Branches in Vice City and Los Santos, with open-now status and a Miami map
- Account opened: processing fee $4.99, welcome gift $0.00, first notification fee on us
- Book an advisor in two taps, safe deposit box 167, Fleeca Card APR on request
- Pay, send, and request with a tiny fee; GTA contacts
- Local notifications for charges, payments, requests, freeze/unfreeze, bookings, and incoming activity, plus a rate-limited $0.08 notification fee
- Changeable account holder and contacts; long-press the balance to edit it
- State persisted on device
- Vault-door app icon, rounded numerals, merchant avatars, custom pay keypad, and light or dark appearance

Bundle ID: `com.dylanlang.fleeca`  
Display name: Fleeca  
Minimum iOS: 16

## Build an unsigned IPA

```sh
cd fleeca-ios
./scripts/build-ipa.sh
```

The IPA is written to `fleeca-ios/build/Fleeca.ipa`. Sign it with AppDB or Sideloadly.

A manual GitHub Actions workflow, **Fleeca unsigned IPA**, builds the same package.

## Simulator screenshots

```
-FleecaScreen home|cards|cardFrozen|cardBack|branches|fees|notifications|pay|welcome
-FleecaHoldSplash
```
