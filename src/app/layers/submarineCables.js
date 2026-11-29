import * as Cesium from 'cesium';
import { createSubmarineCableLayer } from '../../layers/submarineCables/index.js';
import { overlayHost } from './overlayHost.js';

/**
 * Phones and touch-only small screens get the reduced cable detail: the cable
 * lines and landing points stay (and stay pickable), but the 2,629 reference
 * stems are skipped. Those stems roughly double the layer's entity count and
 * were the likeliest cause of the iOS memory crash when the layer was enabled.
 */
export const REDUCED_CABLE_DETAIL_QUERY =
  '(max-width: 720px), (pointer: coarse)';

/** Whether this viewport should build the reduced cable collection. */
export function cableDetailForViewport(windowRef = globalThis.window) {
  try {
    return windowRef?.matchMedia?.(REDUCED_CABLE_DETAIL_QUERY)?.matches
      ? 'reduced'
      : 'full';
  } catch {
    return 'full';
  }
}

/** Wire cable source geometry to the application overlay host. */
export function createApplicationCables(options) {
  return createSubmarineCableLayer({
    detail: cableDetailForViewport(),
    overlayHost,
    screenSpaceEventHandlerFactory: (canvas) =>
      new Cesium.ScreenSpaceEventHandler(canvas),
    mapStackEventTarget: typeof window !== 'undefined' ? window : null,
    ...options,
  });
}
