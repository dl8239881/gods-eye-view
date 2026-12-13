import assert from 'node:assert/strict';
import test from 'node:test';
import * as Cesium from 'cesium';
import {
  applyNativeGlobeCamera,
  createTouchPointerGate,
  installGlobeTouchGate,
  nativeGlobeCameraInputs,
  nativeResolutionScale,
} from './globeInput.js';

function pointer(type, id, x, y, pointerType, timeStamp) {
  return { type, pointerId: id, clientX: x, clientY: y, pointerType, timeStamp };
}

test('one finger rotates, and zoom is only the wheel or a pinch', () => {
  const inputs = nativeGlobeCameraInputs(
    Cesium.CameraEventType,
    Cesium.KeyboardEventModifier,
  );
  assert.deepEqual(inputs.zoomEventTypes, [
    Cesium.CameraEventType.WHEEL,
    Cesium.CameraEventType.PINCH,
  ]);
  assert.deepEqual(inputs.rotateEventTypes, [
    Cesium.CameraEventType.LEFT_DRAG,
    Cesium.CameraEventType.RIGHT_DRAG,
  ]);
  assert.equal(inputs.translateEventTypes, Cesium.CameraEventType.LEFT_DRAG);
  assert.equal(
    inputs.zoomEventTypes.includes(Cesium.CameraEventType.LEFT_DRAG),
    false,
  );
  assert.equal(
    inputs.zoomEventTypes.includes(Cesium.CameraEventType.RIGHT_DRAG),
    false,
  );
  assert.equal(inputs.tiltEventTypes[0], Cesium.CameraEventType.PINCH);
  assert.equal(inputs.enableRotate, true);
  assert.equal(inputs.enableZoom, true);

  const controller = {};
  applyNativeGlobeCamera(controller, inputs);
  assert.equal(controller.zoomEventTypes, inputs.zoomEventTypes);
  assert.equal(controller.rotateEventTypes, inputs.rotateEventTypes);
  assert.equal(controller.enableLook, true);
});

test('a Retina phone does not draw a full 3x framebuffer', () => {
  assert.equal(nativeResolutionScale('medium', 3), 0.5);
  assert.equal(nativeResolutionScale('high', 3), 2 / 3);
  assert.equal(nativeResolutionScale('low', 3), 1 / 3);
  assert.equal(nativeResolutionScale('high', 2), 1);
  assert.equal(nativeResolutionScale('low', 2), 0.5);
  assert.equal(nativeResolutionScale('high', 1), 1);
  assert.equal(nativeResolutionScale('nope', 3), 0.5);
});

test('a second touch on the same finger is not a pinch', () => {
  const gate = createTouchPointerGate();
  const reject = gate.reject;
  assert.equal(reject(pointer('pointerdown', 1, 10, 10, 'touch', 0)), false);
  assert.equal(reject(pointer('pointermove', 1, 80, 10, 'touch', 16)), false);
  // Ghost contact, still on the point where the finger went down.
  assert.equal(reject(pointer('pointerdown', 2, 12, 11, 'touch', 20)), true);
  assert.equal(reject(pointer('pointermove', 2, 12, 11, 'touch', 24)), true);
  assert.equal(reject(pointer('pointerup', 2, 12, 11, 'touch', 30)), true);
  // A real second finger is far enough away to pinch.
  assert.equal(reject(pointer('pointerdown', 3, 90, 40, 'touch', 40)), false);
  // The compatibility mouse that follows a touch must not become another drag.
  assert.equal(reject(pointer('pointerdown', 4, 30, 12, 'mouse', 48)), true);
  assert.equal(reject(pointer('pointermove', 4, 50, 20, 'mouse', 56)), true);
  assert.equal(reject(pointer('pointerup', 1, 30, 12, 'touch', 60)), false);
  assert.equal(reject(pointer('pointerup', 3, 90, 40, 'touch', 64)), false);
  assert.equal(reject(pointer('pointerdown', 5, 8, 8, 'mouse', 70)), false);
});

test('a second finger placed after the drag has left its start is a pinch', () => {
  const gate = createTouchPointerGate();
  const reject = gate.reject;
  assert.equal(reject(pointer('pointerdown', 1, 10, 10, 'touch', 0)), false);
  assert.equal(reject(pointer('pointermove', 1, 80, 90, 'touch', 40)), false);
  assert.equal(reject(pointer('pointerdown', 2, 11, 12, 'touch', 500)), false);
});

test('the same pointer id is not counted twice', () => {
  const gate = createTouchPointerGate();
  assert.equal(
    gate.reject(pointer('pointerdown', 7, 4, 4, 'touch', 0)),
    false,
  );
  assert.equal(gate.reject(pointer('pointerdown', 7, 4, 4, 'touch', 5)), true);
});

test('the capture filter stops only the ghost pointer', () => {
  const seen = [];
  const types = [];
  const target = {
    listener: null,
    addEventListener(type, listener, options) {
      types.push(type);
      this.listener = listener;
      assert.equal(options.capture, true);
    },
    removeEventListener() {},
  };
  installGlobeTouchGate(target);
  assert.deepEqual(types, [
    'pointerdown',
    'pointermove',
    'pointerup',
    'pointercancel',
  ]);

  const real = {
    ...pointer('pointerdown', 1, 10, 10, 'touch', 0),
    stopImmediatePropagation() {
      seen.push('stop');
    },
    preventDefault() {
      seen.push('prevent');
    },
  };
  target.listener(real);
  assert.deepEqual(seen, []);

  const ghost = {
    ...pointer('pointerdown', 2, 11, 10, 'touch', 5),
    stopImmediatePropagation() {
      seen.push('stop');
    },
    preventDefault() {
      seen.push('prevent');
    },
  };
  target.listener(ghost);
  assert.deepEqual(seen, ['stop', 'prevent']);
});
