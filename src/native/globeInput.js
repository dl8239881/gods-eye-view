/**
 * Touch input and drawing cost for the installed iPhone globe.
 *
 * After the scroll lock (touch-action: none, a non-passive touchmove
 * preventDefault, and the web view's pan recognizer turned off), WKWebView
 * delivers the finger twice: the real touch, then a second touch pointer on
 * the same point. Cesium treats every touch pointer as a finger, so that
 * ghost starts a pinch. The ghost stays put while the finger moves, the
 * pinch distance only grows, and the drag zooms in instead of turning the
 * globe. A second finger that is actually somewhere else is a real pinch.
 */

export const DUPLICATE_TOUCH_SLOP_PX = 24;
export const DUPLICATE_TOUCH_WINDOW_MS = 200;

/** Device pixels per CSS pixel. Medium is the phone's default. */
export const NATIVE_QUALITY = {
  low: { pixels: 1, error: 8, cache: 48, fps: 24, fxaa: false },
  medium: { pixels: 1.5, error: 4, cache: 80, fps: 30, fxaa: false },
  high: { pixels: 2, error: 2, cache: 120, fps: 30, fxaa: true },
};

/**
 * @param {string} level `low`, `medium`, or `high`.
 */
export function nativeQuality(level) {
  return NATIVE_QUALITY[level] || NATIVE_QUALITY.medium;
}

/**
 * Cesium multiplies this by the screen's pixel ratio. Cap the framebuffer
 * at the preset's device-pixel budget, and never ask for more than one
 * resolutionScale (that would supersample a non-retina surface).
 * @param {string} level
 * @param {number} devicePixelRatio
 */
export function nativeResolutionScale(level, devicePixelRatio) {
  const ratio = Math.max(1, Number(devicePixelRatio) || 1);
  return Math.min(1, nativeQuality(level).pixels / ratio);
}

/**
 * One finger turns the globe, including a drag iOS reports as a right
 * button. Zoom is the wheel and a real pinch. A vertical one-finger drag
 * is not a zoom.
 * @param {object} cameraEventType Cesium.CameraEventType
 * @param {object} keyboardModifier Cesium.KeyboardEventModifier
 */
export function nativeGlobeCameraInputs(cameraEventType, keyboardModifier) {
  const left = cameraEventType.LEFT_DRAG;
  const right = cameraEventType.RIGHT_DRAG;
  return {
    rotateEventTypes: [left, right],
    translateEventTypes: left,
    zoomEventTypes: [cameraEventType.WHEEL, cameraEventType.PINCH],
    tiltEventTypes: [
      cameraEventType.PINCH,
      { eventType: left, modifier: keyboardModifier.CTRL },
      { eventType: right, modifier: keyboardModifier.CTRL },
    ],
    lookEventTypes: { eventType: left, modifier: keyboardModifier.SHIFT },
    enableRotate: true,
    enableTranslate: true,
    enableTilt: true,
    enableZoom: true,
    enableLook: true,
  };
}

/**
 * Copy `nativeGlobeCameraInputs` onto a screen-space camera controller.
 * @param {object} controller
 * @param {ReturnType<typeof nativeGlobeCameraInputs>} inputs
 */
export function applyNativeGlobeCamera(controller, inputs) {
  controller.rotateEventTypes = inputs.rotateEventTypes;
  controller.translateEventTypes = inputs.translateEventTypes;
  controller.zoomEventTypes = inputs.zoomEventTypes;
  controller.tiltEventTypes = inputs.tiltEventTypes;
  controller.lookEventTypes = inputs.lookEventTypes;
  controller.enableRotate = inputs.enableRotate;
  controller.enableTranslate = inputs.enableTranslate;
  controller.enableTilt = inputs.enableTilt;
  controller.enableZoom = inputs.enableZoom;
  controller.enableLook = inputs.enableLook;
}

const SUSPENDED_KEY = 'globeSuspended';

/** True while a native tab other than Globe is covering the web view. */
export function globeRenderSuspended(documentElement) {
  return documentElement?.dataset?.[SUSPENDED_KEY] === '1';
}

/**
 * @param {HTMLElement|null|undefined} documentElement
 * @param {boolean} suspended
 */
export function setGlobeRenderSuspended(documentElement, suspended) {
  const dataset = documentElement?.dataset;
  if (!dataset) return;
  if (suspended) dataset[SUSPENDED_KEY] = '1';
  else delete dataset[SUSPENDED_KEY];
}

function touchLike(event) {
  return event?.pointerType === 'touch' || event?.pointerType === 'pen';
}

function coincident(x0, y0, x1, y1, slop) {
  const dx = x0 - x1;
  const dy = y0 - y1;
  return dx * dx + dy * dy <= slop * slop;
}

/**
 * Decide which pointer events Cesium must not see.
 * A rejected event is a duplicate of a finger already down, or a mouse
 * event synthesized while that finger is down. Two fingers that are apart
 * both pass, so pinch zoom still works.
 */
export function createTouchPointerGate({
  slop = DUPLICATE_TOUCH_SLOP_PX,
  windowMs = DUPLICATE_TOUCH_WINDOW_MS,
} = {}) {
  const active = new Map();
  const ignored = new Set();
  let clock = 0;

  function at(event) {
    if (Number.isFinite(event?.timeStamp)) return event.timeStamp;
    clock += 1;
    return clock;
  }

  function reject(event) {
    if (!event) return false;
    const id = event.pointerId;
    const type = event.type;

    if (type === 'pointerdown') {
      if (!touchLike(event)) {
        if (event.pointerType === 'mouse' && active.size > 0) {
          ignored.add(id);
          return true;
        }
        return false;
      }
      if (active.has(id) || ignored.has(id)) return true;
      const now = at(event);
      for (const other of active.values()) {
        const onFinger = coincident(
          event.clientX,
          event.clientY,
          other.x,
          other.y,
          slop,
        );
        const age = now - other.downAt;
        const onOrigin =
          age >= 0 &&
          age <= windowMs &&
          coincident(
            event.clientX,
            event.clientY,
            other.originX,
            other.originY,
            slop,
          );
        if (onFinger || onOrigin) {
          ignored.add(id);
          return true;
        }
      }
      active.set(id, {
        x: event.clientX,
        y: event.clientY,
        originX: event.clientX,
        originY: event.clientY,
        downAt: now,
      });
      return false;
    }

    if (type === 'pointermove') {
      if (ignored.has(id)) return true;
      if (!touchLike(event)) {
        return event.pointerType === 'mouse' && active.size > 0;
      }
      const current = active.get(id);
      if (
        current &&
        Number.isFinite(event.clientX) &&
        Number.isFinite(event.clientY)
      ) {
        current.x = event.clientX;
        current.y = event.clientY;
      }
      return false;
    }

    if (type === 'pointerup' || type === 'pointercancel') {
      active.delete(id);
      return ignored.delete(id);
    }

    return false;
  }

  return { reject };
}

/**
 * Capture-phase filter in front of Cesium's bubble listeners.
 * @param {EventTarget|null|undefined} target
 * @param {{ reject: (event: object) => boolean }} [gate]
 * @returns {() => void} Remove the listeners.
 */
export function installGlobeTouchGate(target, gate = createTouchPointerGate()) {
  if (!target?.addEventListener) return () => {};
  const types = ['pointerdown', 'pointermove', 'pointerup', 'pointercancel'];
  const listener = (event) => {
    if (!gate.reject(event)) return;
    event.stopImmediatePropagation?.();
    event.preventDefault?.();
  };
  for (const type of types) {
    target.addEventListener(type, listener, { capture: true });
  }
  let active = true;
  return () => {
    if (!active) return;
    active = false;
    for (const type of types) {
      target.removeEventListener(type, listener, true);
    }
  };
}
