# Changelog

## 0.2.0 - 2026-12-23

### Fixed

- Make the gem work in the real ruby.wasm runtime. Waiting for promises, passing options, callbacks,
  booleans and null/undefined values were all broken because the js gem behaves differently from the
  mock used in the specs.
- `CompositionLayer#on_redraw=` handlers receive a `LayerEvent`, can wait for promises, and no longer abort the
  Ruby VM when they raise.
- Report exceptions raised in callbacks to the browser console instead of aborting the Ruby VM, even if Ruby
  fails to format them.
- Callbacks no longer leak their arguments, such as the `XRFrame` of every frame.
- Collections such as `Session#input_sources` and `Frame#detected_planes` no longer leak up to 48 KB per call of
  `first`, `find`, `any?` and similar methods with Ruby 3.4. `InputHelper#right_controller` was affected too, which
  crashed the Ruby VM after several minutes.
- `Session#request_animation_frame` no longer leaks the block and what it refers to.
- Ended sessions no longer stay in memory together with everything their callbacks refer to.
- `ReferenceSpace#on_reset` and `Lighting::Probe#on_reflection_change` handlers are released when the session ends,
  and redraw handlers when the layer is destroyed or the session ends.
- Raise browser errors as the matching `WebXR::Error` subclass from every method, including attribute readers
  and writers, e.g. when reading `Anchor#anchor_space` after `#delete`.
- Raise `NotSupportedError` naming the missing method or class when the browser lacks a feature, instead of an
  obscure `TypeError`.
- The error for using an expired frame says that waiting for the browser ends the frame.
- `InputSourceEvent#frame` is no longer reported as active after the event, nor as an animation frame.
- `Session#image_trackability` works in Chromium, which names the method differently from the specification.
- `Session#end_session` can be called again while the session is ending, e.g. by a double click.
- `WebXR.available?` returns false outside of a browser instead of raising a `NameError`.
- `SessionManager` says so when WebXR is missing because the page was not loaded over HTTPS.
- `Session#mode` and `Session#ended?` no longer rely on properties that `XRSession` does not have.
- `Session#render_state` no longer returns stale values after `#update_render_state`.
- `Session#request_animation_frame` yields a `Frame` as documented.
- `AR::Ray.new` accepts a direction, and defaults the origin to zero.
- `RigidTransform.new` with only some coordinates no longer yields NaN in the Immersive Web Emulator.
- Visibility mask vertices are read as X, Y pairs.
- `InputSourceEvent#session` returns the session.
- `RenderingHelper` clears the framebuffer without wiping views that are already rendered, when given `clear_color`.
- `SessionManager` requests the reference space as a required feature.

### Added

- `HapticActuator#pulse` accepts `wait: false`, to vibrate while handling a frame.
- `RenderingHelper#reference_space=` and `InputHelper#reference_space=`, to move the user.
- `InputHelper#each_button_press`, for buttons without events such as A, B and the thumbstick.
- A warning in the browser console when waiting in a block where ruby.wasm can corrupt the result, e.g. of `map`.
- `Session#each_frame`, `Session#wait_until_end` and the `trackedsourceschange` event.
- `System#offer_session`.
- `Frame#hand_joints`, `Hand::JointData` and `InputHelper#pinching?`.
- `Frame#body_joints`, which reads all joints of a tracked body at once.
- `RigidTransform#*`, `#transform_point`, `#transform_direction` and `#forward`, `AR::Ray#point_at`,
  and `Pose#position`, `#orientation` and `#matrix`.
- `js_matrix`, `js_projection_matrix` and `js_view_matrix` for passing matrices to WebGL without copying.
- WebGPU depth information, and the projection matrix and transform of depth information.
- Wrappers of the same JS object are equal and can be used as Hash keys.
- `dist/webxr.rb`, the whole gem in a single file for loading with a script tag.
- `WebXR.callback`, which lets event handlers of the page wait for promises, e.g. to request a session.
- Marker tracking: `Frame#marker_tracking_results`, `Session#marker_tracking_active?`,
  `#pause_marker_tracking` and `#resume_marker_tracking`.
- `FisheyeLayer` and `MediaBinding#create_fisheye_layer`.
- `System#make_xr_compatible`, which `RenderingHelper#setup_layer` now calls.
- `examples/run_ruby.html`, which runs the Ruby examples in the browser, and `examples/cubes.rb`, which draws with WebGL.

### Changed

- `SessionManager#start_session` with a block waits until the session ends instead of ending it when the block returns.
- `Session#on` and `#off` raise `ArgumentError` for unknown events.
- `Frame#fill_poses` requires all three arguments, as `XRFrame.fillPoses` does.
- `#depth_in_meters` is only defined on `Depth::CPUInformation`, as in the specification.
- Matrices, positions and orientations are cached and frozen.
- Typed arrays are copied to Ruby in bulk.
- `RigidTransform.new` and `RigidTransform#*` make a single JS call.
- Event handlers and frame callbacks start about twice as fast.

## 0.1.0 - 2026-01-03

- Initial release.