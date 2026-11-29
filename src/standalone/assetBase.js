const PUBLIC_ASSET_ORIGIN = 'https://godseyeview.ai';

/**
 * Resolve the asset directory used by the Director tools.
 *
 * Normal web builds use the app's own HTTP(S) origin. Packaged iOS WebViews
 * can report a `file:` or custom scheme URL, which cannot be used as the
 * trusted asset source; use the published app origin for those native cases.
 */
export function standaloneAssetBaseUrl({
  appBaseUrl = globalThis.GEV_APP_BASE_URL,
  documentBaseUrl = globalThis.document?.baseURI,
  locationHost = globalThis.location?.hostname,
} = {}) {
  for (const candidate of [appBaseUrl, documentBaseUrl]) {
    if (!candidate) continue;
    try {
      const url = new URL(candidate);
      if (url.protocol === 'http:' || url.protocol === 'https:')
        return new URL('/scene-assets/', url.origin).href;
      if (
        url.hostname === 'localhost' ||
        url.hostname === '127.0.0.1' ||
        url.hostname === '[::1]'
      )
        return new URL('/scene-assets/', `https://${url.hostname}`).href;
    } catch {
      // Try the next source, then use the public app origin below.
    }
  }

  if (
    locationHost === 'localhost' ||
    locationHost === '127.0.0.1' ||
    locationHost === '[::1]'
  )
    return new URL('/scene-assets/', `https://${locationHost}`).href;

  return new URL('/scene-assets/', PUBLIC_ASSET_ORIGIN).href;
}
