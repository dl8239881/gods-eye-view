# BuckMe (iOS fan app)

Standalone SwiftUI novelty app inspired by the look of a Vice City phone banking UI. It is cosmetic only: no real money, no bank, no accounts, no network, and no API keys.

This is an unofficial fan project. It is not affiliated with any game publisher. Artwork, the purple `b` mark, and the in-app card are original.

## Features

- Checking balance with no cap, shown as Unlimited
- Haptics and balance/count animations, including Reduce Motion
- Local bank alerts with an in-app banner
- Family Savings with five goals; Buck Yourself is one-way
- Pay Someone, Request Payment, and an inbox for incoming/outgoing requests
- Transactions seeded with Vice-flavored merchants
- ATM Finder using MapKit pins around Miami as a stand-in for Vice City
- Perks such as 20% off RydeMe
- Changeable account holder name and contacts
- In-app wallet card with tilt sheen and flip (not a real `.pkpass`)
- Local persistence via Codable + UserDefaults
- Long-press the balance to edit it for show; Reset in Settings

Bundle ID: `com.dylanlang.buckme`  
Display name: `BuckMe`  
Minimum iOS: 16

## Build an unsigned IPA

On a Mac with Xcode:

```sh
cd buckme-ios
./scripts/build-ipa.sh
```

The IPA is written to `buckme-ios/build/BuckMe.ipa`. Sign it with AppDB or Sideloadly.

A manual GitHub Actions workflow, **BuckMe unsigned IPA**, builds the same unsigned package on `macos-latest`.

## Simulator screenshots

Launch arguments jump to a screen:

```
-BuckMeScreen home|checking|savings|pay|payAmount|payConfirm|paySuccess|request|requestAmount|requestSuccess|buck|transactions|atm|perks|card|cardBack|inbox|settings|contacts
```
