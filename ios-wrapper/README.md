# iOS wrapper

This Cordova shell loads the hosted app because the web client depends on the
project's same-origin `/api` routes. A static IPA cannot run the Node/Vite
backend itself.

For a free personal deployment:

1. Push this repository to GitHub.
2. In Render, create a new Blueprint from the repository and apply `render.yaml`.
   The free service sleeps when idle, so the first request after a quiet period
   can take a little while. Render's hostname is added to the server's exact
   Host allowlist at runtime. Provider Settings is intentionally not trusted
   for public visitors (`GEV_KEY_SETUP_TRUSTED_PEERS=none`).
3. Copy the service's HTTPS origin, then build:

   ```sh
   GEV_MOBILE_APP_URL=https://your-service.onrender.com \
     ./ios-wrapper/build-ipa.sh
   ```

The result is an unsigned IPA for re-signing with AppDB. The app requires an
internet connection and the Render service to be awake. Do not add private
provider keys to a publicly reachable instance.
