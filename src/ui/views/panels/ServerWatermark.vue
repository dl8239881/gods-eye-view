<script setup>
import { onBeforeUnmount, onMounted, ref } from 'vue';

/**
 * The top-edge watermark: whether the app's own backend answers, the build
 * version and the handle. It is deliberately small and non-interactive so it
 * never competes with the globe or the phone shell.
 *
 * The probe is a same-origin `/api/health` request (server/standalone/health.js).
 * A static package or a sleeping host has no such route, so the watermark
 * honestly reads offline until the backend answers again. The poll is paused
 * while the page is hidden and re-run when it returns or the network changes.
 */
const APP_VERSION = 'v.0285.4.8';
const APP_HANDLE = '@dylanlang';
const HEALTH_URL = '/api/health';
const POLL_MS = 30_000;
const TIMEOUT_MS = 4_000;

/** 'checking' until the first answer, then 'online' or 'offline'. */
const status = ref('checking');
// The client is a browser app; a Node test process has no backend to probe and
// would only log a failed socket. Keep the probe to real browser runtimes.
const inNode = Boolean(globalThis.process?.versions?.node);
let pollTimer = null;
let controller = null;

async function probe() {
  if (typeof fetch !== 'function' || inNode) {
    status.value = 'offline';
    return;
  }
  controller?.abort();
  controller =
    typeof AbortController === 'function' ? new AbortController() : null;
  const timeout = setTimeout(() => controller?.abort(), TIMEOUT_MS);
  try {
    const response = await fetch(HEALTH_URL, {
      method: 'GET',
      cache: 'no-store',
      credentials: 'same-origin',
      headers: { Accept: 'application/json' },
      signal: controller?.signal,
    });
    status.value = response.ok ? 'online' : 'offline';
  } catch {
    status.value = 'offline';
  } finally {
    clearTimeout(timeout);
  }
}

function schedule() {
  clearTimeout(pollTimer);
  pollTimer = setTimeout(async () => {
    await probe();
    schedule();
  }, POLL_MS);
  // Node's timer objects can opt out of holding the process open; browser
  // timers are numbers and simply ignore this.
  pollTimer?.unref?.();
}

function recheck() {
  if (typeof document !== 'undefined' && document.visibilityState === 'hidden')
    return;
  void probe();
}

onMounted(() => {
  void probe();
  schedule();
  document.addEventListener?.('visibilitychange', recheck);
  window.addEventListener?.('online', recheck);
  window.addEventListener?.('offline', recheck);
});

onBeforeUnmount(() => {
  clearTimeout(pollTimer);
  pollTimer = null;
  controller?.abort();
  controller = null;
  document.removeEventListener?.('visibilitychange', recheck);
  window.removeEventListener?.('online', recheck);
  window.removeEventListener?.('offline', recheck);
});
</script>

<template>
  <div
    id="app-watermark"
    :data-status="status"
    role="status"
    aria-live="polite"
    aria-atomic="true"
  >
    <span class="aw-dot" aria-hidden="true"></span>
    <span class="aw-status">{{
      status === 'online'
        ? 'SERVER ONLINE'
        : status === 'offline'
          ? 'SERVER OFFLINE'
          : 'SERVER CHECK'
    }}</span>
    <span class="aw-sep" aria-hidden="true">·</span>
    <span class="aw-version">{{ APP_VERSION }}</span>
    <span class="aw-sep" aria-hidden="true">·</span>
    <span class="aw-handle">{{ APP_HANDLE }}</span>
  </div>
</template>
