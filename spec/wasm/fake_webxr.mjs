// A small WebXR implementation that is as strict about its arguments as browsers are.

export class DOMPointReadOnly {
  constructor(x = 0, y = 0, z = 0, w = 1) {
    Object.assign(this, { x, y, z, w });
  }
}

const point = ({ x = 0, y = 0, z = 0, w = 1 } = {}) => new DOMPointReadOnly(x, y, z, w);

const rotate = ({ x, y, z, w }, v) => {
  const tx = 2 * (y * v.z - z * v.y);
  const ty = 2 * (z * v.x - x * v.z);
  const tz = 2 * (x * v.y - y * v.x);
  return {
    x: v.x + w * tx + y * tz - z * ty,
    y: v.y + w * ty + z * tx - x * tz,
    z: v.z + w * tz + x * ty - y * tx,
  };
};

class XRRigidTransform {
  constructor(position = {}, orientation = {}) {
    this.position = point(position);
    if (this.position.w !== 1) throw new TypeError("position.w must be 1");
    const q = point(orientation);
    const length = Math.hypot(q.x, q.y, q.z, q.w);
    this.orientation = point({ x: q.x / length, y: q.y / length, z: q.z / length, w: q.w / length });
  }

  get matrix() {
    const o = this.orientation;
    const p = this.position;
    const [i, j, k] = [{ x: 1, y: 0, z: 0 }, { x: 0, y: 1, z: 0 }, { x: 0, y: 0, z: 1 }].map((v) => rotate(o, v));
    return new Float32Array([i.x, i.y, i.z, 0, j.x, j.y, j.z, 0, k.x, k.y, k.z, 0, p.x, p.y, p.z, 1]);
  }

  get inverse() {
    const { x, y, z, w } = this.orientation;
    const conjugate = { x: -x, y: -y, z: -z, w };
    const p = rotate(conjugate, this.position);
    return new XRRigidTransform({ x: -p.x, y: -p.y, z: -p.z }, conjugate);
  }
}

class XRRay {
  constructor(origin = {}, direction = {}) {
    if (origin instanceof XRRigidTransform) {
      this.origin = origin.position;
      this.direction = point({ ...rotate(origin.orientation, { x: 0, y: 0, z: -1 }), w: 0 });
      return;
    }
    const { x = 0, y = 0, z = -1, w = 0 } = direction;
    if (w !== 0) throw new TypeError("direction.w must be 0");
    const length = Math.hypot(x, y, z);
    this.origin = point(origin);
    this.direction = point({ x: x / length, y: y / length, z: z / length, w });
  }
}

class XRSpace extends EventTarget {
  constructor(transform = new XRRigidTransform()) {
    super();
    this.transform = transform;
  }
}

class XRReferenceSpace extends XRSpace {
  getOffsetReferenceSpace(offset) {
    assertInstance(offset, XRRigidTransform);
    return new XRReferenceSpace(offset);
  }
}

class XRHand {
  static JOINTS = [
    "wrist",
    ...["metacarpal", "phalanx-proximal", "phalanx-distal", "tip"].map((part) => `thumb-${part}`),
    ...["index", "middle", "ring", "pinky"].flatMap((finger) =>
      ["metacarpal", "phalanx-proximal", "phalanx-intermediate", "phalanx-distal", "tip"].map(
        (part) => `${finger}-finger-${part}`,
      ),
    ),
  ];

  #joints = new Map(
    XRHand.JOINTS.map((jointName, i) => {
      const space = new XRSpace(new XRRigidTransform({ x: i / 128 }));
      return [jointName, Object.assign(space, { jointName, radius: 0.0078125 })];
    }),
  );

  get size() {
    return this.#joints.size;
  }
  get(name) {
    if (!XRHand.JOINTS.includes(name)) throw new TypeError(`${name} is not an XRHandJoint`);
    return this.#joints.get(name);
  }
  values() {
    return this.#joints.values();
  }
}

const assertInstance = (value, type) => {
  if (!(value instanceof type)) throw new TypeError(`parameter is not of type '${type.name}'`);
};

const PROJECTION = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, -1, -1, 0, 0, -0.5, 0];

class XRFrame {
  constructor(session) {
    this.session = session;
    this.predictedDisplayTime = 16.5;
    this.trackedAnchors = session.anchors;
    this.body = session.body;
    this.active = true;
  }

  #assertActive() {
    if (!this.active) throw new DOMException("XRFrame is not active", "InvalidStateError");
  }

  getViewerPose(space) {
    this.#assertActive();
    assertInstance(space, XRReferenceSpace);
    const views = ["left", "right"].map((eye, index) => ({
      eye,
      index,
      projectionMatrix: new Float32Array(PROJECTION),
      transform: new XRRigidTransform({ x: index ? 0.03125 : -0.03125, y: 1.5 }),
    }));
    return { transform: new XRRigidTransform({ y: 1.5 }), emulatedPosition: false, views };
  }

  getPose(space, baseSpace) {
    this.#assertActive();
    assertInstance(space, XRSpace);
    assertInstance(baseSpace, XRSpace);
    return { transform: space.transform, emulatedPosition: true, linearVelocity: null };
  }

  getJointPose(joint, baseSpace) {
    const pose = this.getPose(joint, baseSpace);
    return pose.transform ? { ...pose, radius: joint.radius } : null;
  }

  fillPoses(spaces, baseSpace, transforms) {
    this.#assertActive();
    assertInstance(transforms, Float32Array);
    if (spaces.some((space) => !space.transform)) return false;
    spaces.forEach((space, i) => transforms.set(this.getPose(space, baseSpace).transform.matrix, i * 16));
    return true;
  }

  fillJointRadii(spaces, radii) {
    assertInstance(radii, Float32Array);
    spaces.forEach((space, i) => (radii[i] = space.radius));
    return true;
  }

  getLightEstimate(probe) {
    this.#assertActive();
    assertInstance(probe, XRLightProbe);
    return {
      sphericalHarmonicsCoefficients: new Float32Array(27).fill(0.5),
      primaryLightDirection: point({ y: 1, w: 0 }),
      primaryLightIntensity: point(),
    };
  }

  getMarkerTrackingResults() {
    this.#assertActive();
    if (!this.session.markerTrackingActive) return [];
    return this.session.markers.map((marker, i) => ({ marker, trackingState: i ? "emulated" : "tracked" }));
  }

  getHitTestResults(source) {
    this.#assertActive();
    const transform = new XRRigidTransform({ z: -2 });
    return [{ source, getPose: () => ({ transform }), createAnchor: () => this.createAnchor(transform, new XRSpace()) }];
  }

  async createAnchor(transform, space) {
    this.#assertActive();
    assertInstance(transform, XRRigidTransform);
    assertInstance(space, XRSpace);
    const anchor = { anchorSpace: new XRSpace(transform), delete: () => this.session.anchors.delete(anchor) };
    this.session.anchors.add(anchor);
    return anchor;
  }
}

class XRSession extends EventTarget {
  #callbacks = new Map();
  #lastHandle = 0;
  #ended = false;
  visibilityState = "visible";
  frameRate = 90;
  supportedFrameRates = new Float32Array([72, 90]);
  enabledFeatures = Object.freeze(["viewer", "local"]);
  isSystemKeyboardSupported = false;
  renderState = { depthNear: 0.1, depthFar: 1000, baseLayer: null };
  anchors = new Set();
  body = new Map(["hips", "head"].map((jointName, y) => [jointName, Object.assign(new XRSpace(new XRRigidTransform({ y })), { jointName })]));
  markerTrackingActive = false;
  markers = [
    { markerSpace: new XRSpace(), payloadString: "https://example.com", extent: { widthInMeters: 0.25, heightInMeters: 0.5 } },
    { markerSpace: new XRSpace(), payloadString: null, extent: null },
  ];
  inputSources = ["left", "right"].map((handedness) => ({
    handedness,
    targetRayMode: "tracked-pointer",
    targetRaySpace: new XRSpace(new XRRigidTransform({ x: 1 })),
    gripSpace: null,
    profiles: ["generic-trigger"],
    gamepad: {
      axes: [0, 0, 0.5, -0.25],
      buttons: [{ pressed: handedness === "left", touched: true, value: 0.75 }],
    },
    hand: new XRHand(),
    skipRendering: false,
  }));

  constructor(mode, init) {
    super();
    this.init = init;
    this.grantedSpaces = ["viewer", "local", ...(init.requiredFeatures ?? []), ...(init.optionalFeatures ?? [])];
  }

  updateRenderState(state) {
    if (state.baseLayer) assertInstance(state.baseLayer, XRWebGLLayer);
    state.layers?.forEach((layer) => assertInstance(layer, XRCompositionLayer));
    this.renderState = { ...this.renderState, ...state };
  }

  async requestReferenceSpace(type) {
    if (!this.grantedSpaces.includes(type)) throw new DOMException(`${type} was not granted`, "NotSupportedError");
    return new XRReferenceSpace();
  }

  async requestHitTestSource({ space, entityTypes, offsetRay }) {
    assertInstance(space, XRSpace);
    if (offsetRay) assertInstance(offsetRay, XRRay);
    return { entityTypes, cancel() {} };
  }

  async requestLightProbe() {
    return new XRLightProbe();
  }

  pauseMarkerTracking() {
    this.markerTrackingActive = false;
  }

  resumeMarkerTracking() {
    this.markerTrackingActive = true;
  }

  requestAnimationFrame(callback) {
    if (this.#ended) return 0;
    const handle = ++this.#lastHandle;
    this.#callbacks.set(handle, callback);
    setTimeout(() => {
      if (!this.#callbacks.delete(handle)) return;
      const frame = new XRFrame(this);
      callback(handle * 11, frame);
      frame.active = false;
    }, 1);
    return handle;
  }

  cancelAnimationFrame(handle) {
    this.#callbacks.delete(handle);
  }

  // Dispatches synchronously, as the Immersive Web Emulator does.
  async end() {
    if (this.#ended) throw new DOMException("session has ended", "InvalidStateError");
    this.#ended = true;
    this.#callbacks.clear();
    this.dispatchEvent(Object.assign(new Event("end"), { session: this }));
  }

  // Test helper standing in for user input
  fireSelect() {
    const frame = new XRFrame(this);
    this.dispatchEvent(Object.assign(new Event("select"), { frame, inputSource: this.inputSources[1] }));
    frame.active = false;
  }
}

class XRWebGLLayer extends EventTarget {
  static getNativeFramebufferScaleFactor(session) {
    assertInstance(session, XRSession);
    return 1.5;
  }

  constructor(session, context, { antialias = true, ignoreDepthValues = false } = {}) {
    super();
    assertInstance(session, XRSession);
    Object.assign(this, { antialias, ignoreDepthValues, framebuffer: null, framebufferWidth: 200, framebufferHeight: 100 });
  }

  getViewport(view) {
    return { x: view.index * 100, y: 0, width: 100, height: 100 };
  }
}

class XRLightProbe extends EventTarget {
  probeSpace = new XRSpace();
}

// WebIDL attributes convert or reject the values assigned to them
const attribute = (type, name, convert) => {
  const key = Symbol(name);
  Object.defineProperty(type.prototype, name, {
    get() {
      return this[key];
    },
    set(value) {
      this[key] = convert(value);
    },
  });
};
const instanceOf = (type) => (value) => {
  assertInstance(value, type);
  return value;
};
const float = (value) => {
  if (!Number.isFinite(Number(value))) throw new TypeError("The provided float value is non-finite");
  return Number(value);
};
const nullable = (convert) => (value) => (value == null ? null : convert(value));

class XRCompositionLayer extends EventTarget {
  destroy() {}

  constructor(init, defaults = {}) {
    super();
    Object.assign(this, { layout: "mono", opacity: 1, blendTextureSourceAlpha: false }, defaults, init);
  }

  // Test helper standing in for the compositor
  fireRedraw() {
    this.dispatchEvent(Object.assign(new Event("redraw"), { layer: this }));
  }
}
attribute(XRCompositionLayer, "opacity", float);
attribute(XRCompositionLayer, "blendTextureSourceAlpha", Boolean);

class XRProjectionLayer extends XRCompositionLayer {
  textureWidth = 128;
  textureHeight = 64;
}
attribute(XRProjectionLayer, "fixedFoveation", nullable(float));
attribute(XRProjectionLayer, "deltaPose", nullable(instanceOf(XRRigidTransform)));

const spatialLayer = (name) => {
  const type = {
    [name]: class extends XRCompositionLayer {
      constructor(init, defaults) {
        if (!init.space) throw new TypeError("required member space is undefined.");
        super(init, defaults);
      }
    },
  }[name];
  attribute(type, "space", instanceOf(XRSpace));
  attribute(type, "transform", instanceOf(XRRigidTransform));
  attribute(type, "orientation", instanceOf(DOMPointReadOnly));
  return type;
};
const XRQuadLayer = spatialLayer("XRQuadLayer");
const XRCubeLayer = spatialLayer("XRCubeLayer");
const XREquirectLayer = spatialLayer("XREquirectLayer");
const XRFisheyeLayer = spatialLayer("XRFisheyeLayer");

class XRWebGLBinding {
  constructor(session) {
    assertInstance(session, XRSession);
  }
  createProjectionLayer(init) {
    return new XRProjectionLayer(init);
  }
  createQuadLayer(init) {
    return new XRQuadLayer(init, { width: 1, height: 1 });
  }
  createCubeLayer(init) {
    return new XRCubeLayer(init);
  }
  getSubImage(layer, frame) {
    assertInstance(layer, XRCompositionLayer);
    assertInstance(frame, XRFrame);
    return { viewport: { x: 0, y: 0, width: layer.viewPixelWidth, height: layer.viewPixelHeight }, depthStencilTexture: null };
  }
  getViewSubImage(layer, view) {
    assertInstance(layer, XRProjectionLayer);
    return { viewport: { x: 0, y: 0, width: 128, height: 64 }, imageIndex: view.index, colorTextureWidth: 128, colorTextureHeight: 64, depthStencilTextureWidth: null };
  }
}

class XRMediaBinding {
  constructor(session) {
    assertInstance(session, XRSession);
  }
  createEquirectLayer(video, init) {
    return new XREquirectLayer(init);
  }
  createFisheyeLayer(video, init) {
    if (!Number.isFinite(init.lens?.fieldOfView)) throw new TypeError("required member fieldOfView is undefined.");
    return new XRFisheyeLayer(init);
  }
}

class XRSystem extends EventTarget {
  async isSessionSupported(mode) {
    return mode !== "immersive-ar";
  }

  async requestSession(mode, init = {}) {
    if (mode === "immersive-ar") throw new DOMException("AR is not supported", "NotSupportedError");
    return new XRSession(mode, init);
  }
}

export function install() {
  Object.assign(globalThis, { DOMPointReadOnly, XRRigidTransform, XRRay, XRWebGLLayer, XRWebGLBinding, XRMediaBinding });
  Object.defineProperty(globalThis.navigator, "xr", { value: new XRSystem(), configurable: true });
}
