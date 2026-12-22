# Southern Cross Bank (iOS)

SwiftUI banking app for Southern Cross Bank: deep navy and gold, Southern Cross emblem, AUD accounts, PayID, live market data, CarPlay glance screens, and an Apple Wallet store card.

Bundle ID: `com.dylanlang.southerncross`  
Display name: Southern Cross  
Minimum iOS: 16

Artwork, the constellation mark, and the SCB debit card are original.

## Features

- Everyday, Bonus Saver (goals and bonus interest) and credit card accounts
- Long-press a balance or account chip to edit the balance and holder name
- Pay anyone / PayID, request money with inbox, transfers, scheduled payments
- Contacts import with `CNContactStore` and `CNContactPickerViewController`
- Face ID and 4/6-digit PIN lock, Keychain-hashed PIN, lockout after 5 wrong tries
- Savings goals with progress rings, Everyday transfers, round-ups, and a round-up history
- Home Screen and Lock Screen widgets via the `SouthernCrossWidgets` extension
- Invest tab with live Yahoo Finance quotes, search, watchlist stars and sparklines, charts, buy/sell from Everyday, portfolio P/L, and price alerts
- Requested payments settle automatically within five minutes, including after the app is backgrounded
- Original SCB debit card with flip, holographic tilt, freeze and card controls
- Spending insights, branch and ATM map (Geraldton WA and Perth), local notifications, background quote refresh
- CarPlay balances, portfolio, recent transactions, nearby branches
- Add to Apple Wallet using a signed storeCard `.pkpass`

## Build an unsigned IPA

```sh
cd southerncross-ios
./scripts/build-ipa.sh
```

The IPA is written to `southerncross-ios/build/SouthernCross.ipa`. Sign it with AppDB.

The package embeds `SouthernCrossWidgets.appex` (`com.dylanlang.southerncross.widgets`). Widgets read balances, goals, and the watchlist from App Group `group.com.dylanlang.southerncross`. After AppDB re-signs the IPA, keep that App Group on both the app and the widget extension. If the signer drops the group, widgets still install but show placeholder figures until the entitlement is restored.

A GitHub Actions workflow, **Southern Cross unsigned IPA**, builds the same package.

## CarPlay

The driving-task entitlement lives in `SouthernCross/SouthernCross-CarPlay.entitlements` and is **not** applied to the default unsigned build. The app builds and runs without it.

To enable CarPlay after AppDB signing:

1. Confirm the Apple Developer account has `com.apple.developer.carplay-driving-task`.
2. When signing, use `SouthernCross-CarPlay.entitlements` (or add that key in AppDB’s entitlements editor).
3. Reinstall the signed IPA and connect CarPlay or the CarPlay simulator.

## Apple Wallet pass

Payment-card provisioning needs an issuer entitlement. Southern Cross instead adds a **store card** pass to the real Wallet app.

### Create a Pass Type ID and certificate

1. Open [Certificates, Identifiers & Profiles](https://developer.apple.com/account/resources/identifiers/list).
2. Identifiers → **+** → **Pass Type IDs**. Use a reverse-DNS id such as `pass.com.dylanlang.southerncross`.
3. Create a Certificate Signing Request in Keychain Access (Certificate Assistant → Request a Certificate From a Certificate Authority).
4. Certificates → **+** → **Pass Type ID Certificate**, choose the Pass Type ID, upload the CSR, download the `.cer`.
5. Open the `.cer` in Keychain Access, export the certificate **and** private key as a `.p12`, and set a password.
6. Note your **Team ID** from the Apple Developer membership page.

### Add the pass from the iPhone

1. In Southern Cross, open **More → Apple Wallet pass**.
2. Import the `.p12`, enter its password, Pass Type ID and Team ID.
3. Tap **Add to Apple Wallet**. The app builds `pass.json`, icons, `manifest.json` (SHA-1), and a PKCS#7 detached signature using the imported identity plus the bundled Apple WWDR G4 certificate, then presents Wallet.

If no certificate is imported, the Add to Apple Wallet button opens that setup screen.

### Sign a pass on a Mac

```sh
cd southerncross-ios
./tools/make-pass.sh /path/to/pass.p12 'p12-password' pass.com.dylanlang.southerncross TEAMID
```

The signed file is written to `tools/pass-out/SouthernCross.pkpass`. AirDrop it to the iPhone or open it in Wallet.

## Simulator screenshots

```
-SCBHoldSplash
-SCBSetupPIN 2580
-SCBUnlock
-SCBSkipOnboarding
-SCBScreen splash|lock|home|invest|stock|pay|card|contacts|wallet|goals|roundups|alerts|widgets|request
-SCBRequestDelay 20
```
