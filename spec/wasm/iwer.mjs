// Meta's Immersive Web Emulation Runtime with just enough of a DOM and a room to run in Node.js.
import { DOMPointReadOnly } from "./fake_webxr.mjs";

globalThis.DOMPointReadOnly = DOMPointReadOnly;
globalThis.window = Object.assign(globalThis, { innerWidth: 200, innerHeight: 100, dispatchEvent() {} });
globalThis.requestAnimationFrame = (callback) => setTimeout(() => callback(performance.now()), 1);
globalThis.cancelAnimationFrame = clearTimeout;
globalThis.localStorage = { getItem: () => null, setItem() {} };
const element = () => ({ dataset: {}, style: {}, appendChild() {}, removeChild() {} });
globalThis.document = { createElement: element, body: element() };

const { NativeMesh, NativePlane, XRDevice, XRRigidTransform, metaQuest3 } = await import("iwer");

class Room {
  environmentCanvas = element();
  trackedPlanes = new Set([
    new NativePlane(new XRRigidTransform({ x: 0, y: 0.75, z: -1 }), [{ x: -1, y: 0, z: 1 }, { x: 1, y: 0, z: 1 }, { x: 0, y: 0, z: -1 }], "table"),
  ]);
  trackedMeshes = new Set([
    new NativeMesh(new XRRigidTransform({ x: 0, y: 0, z: -2 }), new Float32Array([0, 0, 0, 1, 0, 0, 0, 1, 0.5]), new Uint32Array([0, 1, 2]), "chair"),
  ]);
  render() {}
  computeHitTestResults() {
    return [new XRRigidTransform({ x: 0, y: 0.75, z: -1 }).matrix];
  }
  computeDepthBuffer(_view, _projection, width, height) {
    return { data: new Float32Array(width * height).fill(1.5).buffer, width, height, rawValueToMeters: 1 };
  }
}

export function install() {
  globalThis.device = new XRDevice(metaQuest3, { stereoEnabled: true });
  globalThis.device.installRuntime({ forceInstall: true });
  globalThis.device.installSEM(Room);
  rejectViewerPosesInInputEvents();
}

// The emulator passes the animation frame to input events, whereas browsers pass one without a viewer pose
function rejectViewerPosesInInputEvents() {
  const { dispatchEvent } = XRSession.prototype;
  const { getViewerPose } = XRFrame.prototype;
  let eventFrame = null;
  XRSession.prototype.dispatchEvent = function (event) {
    eventFrame = event.frame;
    try {
      return dispatchEvent.call(this, event);
    } finally {
      eventFrame = null;
    }
  };
  XRFrame.prototype.getViewerPose = function (space) {
    if (this === eventFrame) throw new DOMException("getViewerPose can only be called on XRFrame objects passed to XRSession.requestAnimationFrame callbacks.", "InvalidStateError");
    return getViewerPose.call(this, space);
  };
}
