# ISFNTIR SKY — HANDOVER (for Cursor / Grok)

## Goal
Rename and modify the open-source **God's Eye View** web app into **ISFNTIR SKY**,
package it as an iOS IPA (signed by AppDB), make live data work, and add a native
CarPlay Driving Task **list** (no globe in CarPlay).

## Environment / paths
- Repo on Mac: `/Users/dylanlang/gods-eye-view`
- Fork: `https://github.com/dl8239881/gods-eye-view` (upstream `bilawalsidhu/gods-eye-view`)
- Original IPA (Airdropped): `/Users/dylanlang/Downloads/GodsEyeView.ipa`
  - Bundle ID: `com.dylanlang.godseyeview`
  - It is a Cordova wrapper containing a copy of the web app (no backend).
- Built unsigned IPA so far: `/Users/dylanlang/Downloads/ISFNTIR-SKY-unsigned.ipa`
  - Name `ISFNTIR SKY`, bundle id `com.dylanlang.godseyeview`, version 1.0.2.
  - Needs AppDB signing. Does NOT have live data (see below).
- Xcode 27.2 installed. User has Apple approval for:
  `com.apple.developer.carplay-driving-task` (CarPlay Driving Task), and a
  provisioning profile that includes it (team shows as Dylan L). Signing issues
  in Xcode were fixed by the user; the Mac Catalyst profile warning is harmless.
- User uses AppDB to sign/install IPAs.

## Work completed (uncommitted changes in repo)
- Renamed app to ISFNTIR SKY in `index.html` (`<title>`, apple-mobile-web-app-title),
  `public/manifest.webmanifest`, `public/logo.svg`, `src/ui/views/SceneChromeView.vue`.
- Replaced PWA icons in `public/icons/` with user's downloaded 512x512 submarine-cable PNG
  (resized to 32/180/192/512/512-maskable via sips).
- Mobile touch polish: `src/ui/styles/mobile-shell.css` (`touch-action: manipulation`,
  `-webkit-touch-callout: none`) and light haptics in `src/ui/mobileShell.js`
  (`navigator.vibrate` on tab press + swipe-dismiss; no-op on iOS).
- Native iOS wrapper under `ios-wrapper/` (Cordova 12 / cordova-ios 8.2):
  - `config.xml` (bundle id, name, icons, mic usage description).
  - `resources/icon-*.png`.
  - `build-ipa.sh` builds web bundle, prepares Cordova, xcodebuild (unsigned), zips IPA.
  - `configure-mobile-wrapper.mjs` rewrites config.xml `<content>` + `<allow-navigation>`
    to a hosted HTTPS origin.
  - `README.md` documents free Render deployment.
- Fixed packaged-WebView asset base crash:
  - `src/standalone/assetBase.js` + test (`assetBase.test.mjs`), used in
    `src/standalone/tools.js`, so file/custom-scheme WebViews use an HTTPS
    `https://godseyeview.ai/scene-assets/` fallback. Unit tests pass.
- Free Render backend config:
  - `render.yaml` (free Docker web service from repo's Dockerfile;
    `GEV_KEY_SETUP_TRUSTED_PEERS=none`).
  - `server/standalone/vite.config.js` adds `RENDER_EXTERNAL_HOSTNAME` to the
    exact host allowlist so hosted `/api` works.
- `npm run build` passes; `node --test src/standalone/assetBase.test.mjs` passes.

## CRITICAL — the remaining blocker: live data
The web client's live feeds (flights, military, vessels, CCTV cameras, satellites,
weather, news, traffic, etc.) call same-origin `/api/...` routes that are served
by this repo's **Node/Vite backend**. A static Cordova IPA cannot run that backend,
so the installed app shows feeds as UNAVAILABLE (see user's screenshots). The
public godseyeview.ai site's `/api` routes return 404, so pointing there does NOT work.

**Fix:** deploy the backend to a free host, then rebuild the IPA so its WebView
loads the app from that HTTPS origin:
1. Push this repo to GitHub.
2. In Render: create a Blueprint from the repo using `render.yaml` (free Docker service).
3. Get the URL (e.g. `https://isfntir-sky.onrender.com`).
4. Rebuild:
   `GEV_MOBILE_APP_URL=https://<your-service>.onrender.com ./ios-wrapper/build-ipa.sh`
5. Sign resulting IPA with AppDB and install.

Render free tier sleeps after ~15 min idle; first load can be slow. Do not put
private API keys on the public instance.

## CarPlay task (NOT done yet)
- Entitlement is already present: `ios-wrapper/platforms/ios/App/Entitlements-*.plist`
  has `com.apple.developer.carplay-driving-task`.
- Need to add a **native CarPlay Driving Task list** (not a globe):
  categories/rows for nearby Cameras, Aircraft, Vessels, Satellites,
  Submarine Cables, and more, using live data from the hosted backend.
- Must be added to Cordova source (a local Cordova plugin or files copied via
  a hook in `config.xml`/build script) so it survives `cordova prepare`, because
  `platforms/ios/` is gitignored and regenerated.
- Suggested approach: Swift `CPTemplateApplicationScene` + `CPListTemplate`
  (root list of categories, detail lists of nearby rows). Fetch JSON from the
  hosted backend. Keep UI glanceable/driving-safe; no full globe/web view.
- Populate from backend endpoints where available: `/api/flights`, `/api/military`,
  `/api/vessels`, `/api/cctv/sources` + `/api/cctv/health`, `/api/celestrak/*`,
  and local bundled cable GeoJSON (`src/data/local_data/telegeography_submarine_cables/`).
  May need small new backend aggregation routes for "nearby" queries.

## Submarine-cable crash on iPhone (NOT fixed)
- Rendering thousands of clamped ground polylines + labels on mobile GPU likely
  exhausts memory / crashes. Candidate mitigation: mobile-only guard reducing
  entity counts, disabling clampToGround/labels, or increasing render throttling
  for `src/layers/submarineCables/*`. Needs device testing once backend is live.

## Latest UI pass (Liquid Glass + watermark)
- Added `src/ui/styles/liquid-glass.css` (imported after `mobile-shell.css`):
  floating frosted tab bar, glass sheets with grab handles, glass panels,
  floating chrome, status chips, dock buttons, reduced-transparency fallback.
- Native-feeling mobile input: viewport now disables user scaling; body uses
  `touch-action: manipulation`, `-webkit-touch-callout: none`, and
  `user-select: none` (re-enabled for inputs, fields and error text).
  `ios-wrapper/config.xml` sets `EnableViewportScale=false` and
  `DisallowOverscroll=true`.
- Added `src/ui/views/panels/ServerWatermark.vue`, rendered from
  `SceneChromeView.vue`: a slim top strip showing `SERVER ONLINE/OFFLINE`,
  `v.0285.4.8` and `@dylanlang`. It polls same-origin `/api/health`.
- Added `server/standalone/health.js` and wired it into
  `server/standalone/vite.config.js`; `render.yaml` now health-checks
  `/api/health`.
- Fixed the loading screen still saying “GOD'S EYE VIEW” (now “ISFNTIR SKY”).
- Reduced the submarine-cable layer on phones (`detail: 'reduced'` from
  `src/app/layers/submarineCables.js`): cable lines and landing points still
  render and stay pickable, but the 2,629 reference stems are skipped. That
  roughly halves the layer's entity count and is the mitigation for the iOS
  crash; desktop keeps the full stems and labels.
- Bumped the Cordova build to 1.0.3.
- `npm run build`, formatting and the full suite (12,069 tests) pass. Rebuild
  the IPA with the Render URL to ship these changes:
  `GEV_MOBILE_APP_URL=https://<service>.onrender.com ./ios-wrapper/build-ipa.sh`.

## Notes / cautions
- `f` and `f.pub` are untracked files in the repo root — do not `git add -A`.
- `ios-wrapper/www/` contains a tracked static copy of the old web build; the
  new wrapper should load the hosted origin instead.
- User is impatient and wants results; be direct and keep changes concrete.

## Suggested prompt to paste into Cursor/Grok
"Continue the ISFNTIR SKY project in /Users/dylanlang/gods-eye-view. Read
HANDOVER.md first. The immediate blocker is live data: help me deploy the Node
backend to a free host (Render via render.yaml), then rebuild the iOS IPA with
GEV_MOBILE_APP_URL=<deployed-url> so /api live feeds work. After that, implement
the native CarPlay Driving Task list (Swift CPTemplateApplicationScene +
CPListTemplate) as a Cordova plugin or prepare hook, wired to the hosted backend,
and add a mobile guard to stop the submarine-cable layer from crashing the iPhone.
Keep all changes concrete and runnable; do not claim done until built/tested."
