# Changelog

## Unreleased

### Fixed

- Make the gem work in the real ruby.wasm runtime. Waiting for promises, passing options, callbacks,
  booleans and null/undefined values were all broken because the js gem behaves differently from the
  mock used in the specs.
- Report exceptions raised in callbacks to the browser console instead of aborting the Ruby VM.
- Raise browser errors as the matching `WebXR::Error` subclass from every method.
- `Session#mode` and `Session#ended?` no longer rely on properties that `XRSession` does not have.
- `Session#render_state` no longer returns stale values after `#update_render_state`.
- `Session#request_animation_frame` yields a `Frame` as documented.
- `AR::Ray.new` accepts a direction, and defaults the origin to zero.
- Visibility mask vertices are read as X, Y pairs.
- `InputSourceEvent#session` returns the session.
- `RenderingHelper` clears the framebuffer without wiping views that are already rendered, when given `clear_color`.
- `SessionManager` requests the reference space as a required feature.

### Added

- `Session#each_frame`, `Session#wait_until_end` and the `trackedsourceschange` event.
- `System#offer_session`.
- `Frame#hand_joints`, `Hand::JointData` and `InputHelper#pinching?`.
- `RigidTransform#*`, `#transform_point`, `#transform_direction` and `#forward`, `AR::Ray#point_at`,
  and `Pose#position`, `#orientation` and `#matrix`.
- `js_matrix`, `js_projection_matrix` and `js_view_matrix` for passing matrices to WebGL without copying.
- WebGPU depth information, and the projection matrix and transform of depth information.
- Wrappers of the same JS object are equal and can be used as Hash keys.
- `examples/run_ruby.html`, which runs the Ruby examples in the browser.

### Changed

- `SessionManager#start_session` with a block waits until the session ends instead of ending it when the block returns.
- `Session#on` and `#off` raise `ArgumentError` for unknown events.
- `Frame#fill_poses` requires all three arguments, as `XRFrame.fillPoses` does.
- `#depth_in_meters` is only defined on `Depth::CPUInformation`, as in the specification.
- Matrices, positions and orientations are cached and frozen.
- Typed arrays are copied to Ruby in bulk.

## 0.1.0 - 2026-01-03

- Initial release.