# frozen_string_literal: true

module WebXR
  # XRFrame - Represents a single frame of an XR session
  # Contains pose and timing information for rendering
  class Frame < JSWrapper
    # @param js_frame [JS::Object] The XRFrame JavaScript object
    # @param session [Session, nil] The session this frame belongs to, if already wrapped
    # @param animation_frame [Boolean] false for the frames of input events
    def initialize(js_frame, session = nil, animation_frame: true)
      super(js_frame)
      @session = session
      @active = true
      @animation_frame = animation_frame
    end

    # Get the session this frame belongs to
    # @return [Session]
    def session
      @session ||= Session.new(js_prop(:session))
    end

    # Get the predicted display time
    # @return [Float] Time in milliseconds
    def predicted_display_time
      js_float(:predictedDisplayTime) || 0.0
    end

    # Get the viewer pose relative to a reference space
    # @param reference_space [ReferenceSpace] The reference space
    # @return [ViewerPose, nil]
    def viewer_pose(reference_space)
      js_pose = js_call(:getViewerPose, reference_space.js)
      return nil if js_pose.nil?

      ViewerPose.new(js_pose)
    end

    # Get a pose relative to a base space
    # @param space [Space] The space to get the pose for
    # @param base_space [Space] The base reference space
    # @return [Pose, nil]
    def pose(space, base_space)
      js_pose = js_call(:getPose, space.js, base_space.js)
      return nil if js_pose.nil?

      Pose.new(js_pose)
    end

    # Get a joint pose (for hand tracking)
    # @param joint [Hand::JointSpace] The joint space
    # @param base_space [Space] The base reference space
    # @return [Hand::JointPose, nil]
    def joint_pose(joint, base_space)
      js_pose = js_call(:getJointPose, joint.js, base_space.js)
      return nil if js_pose.nil?

      Hand::JointPose.new(js_pose)
    end

    # Fill joint poses for an entire hand
    # @param _hand [Hand::Hand] Unused, kept for compatibility
    # @param base_space [Space] The base reference space
    # @param joint_spaces [Array<Hand::JointSpace>] Array of joint spaces
    # @param float32_array [JS::Object] Float32Array to fill
    # @return [Boolean] True if all poses were filled
    def fill_joint_poses(_hand, base_space, joint_spaces, float32_array)
      fill_poses(joint_spaces, base_space, float32_array)
    end

    # Fill a transform array with the poses of many spaces in a single call
    # @param spaces [Array<Space>] Array of spaces
    # @param base_space [Space] The base reference space
    # @param float32_array [JS::Object] Float32Array to fill with 16 elements per space
    # @return [Boolean] True if all transforms were filled
    def fill_poses(spaces, base_space, float32_array)
      js_call(:fillPoses, spaces, base_space, float32_array) == true
    end

    # Get the poses of all joints of a hand in a few JS calls, which is much
    # faster than calling #joint_pose for each joint.
    # @param hand [Hand::Hand] The hand object
    # @param base_space [Space] The base reference space
    # @return [Hash{String=>Hand::JointData}, nil] Joint data by joint name,
    #   or nil if any joint is not tracked
    def hand_joints(hand, base_space)
      js_spaces = JS.global[:Array].call(:from, hand.js.call(:values))
      radii = js_new(:Float32Array, js_spaces[:length].to_i)
      matrices = joint_matrices(js_spaces, base_space)
      return nil unless matrices && js_call(:fillJointRadii, js_spaces, radii) == true

      Hand::JOINTS.zip(matrices, Interop.numbers(radii, :Float32Array)).to_h do |name, matrix, radius|
        [name, Hand::JointData.new(name:, matrix:, radius:)]
      end
    end

    # Get the poses of all joints of the tracked body in a few JS calls, which is
    # much faster than calling #pose for each joint.
    # @param base_space [Space] The base reference space
    # @return [Hash{String=>Hand::JointData}, nil] Joint data by joint name, with a radius of nil,
    #   or nil if the body is not tracked
    def body_joints(base_space)
      js_body = js_prop(:body)
      return nil if js_body.nil?

      matrices = joint_matrices(JS.global[:Array].call(:from, js_body.call(:values)), base_space)
      names = JS.global[:Array].call(:from, js_body.call(:keys)).call(:join, ",").to_s.split(",")
      matrices && names.zip(matrices).to_h do |name, matrix|
        [name, Hand::JointData.new(name:, matrix:, radius: nil)]
      end
    end

    # Fill joint radii for an entire hand.
    # @param joint_spaces [Array<Hand::JointSpace>] Array of joint spaces
    # @param float32_array [JS::Object] Float32Array to fill
    # @return [Boolean] True if all radii were filled
    def fill_joint_radii(joint_spaces, float32_array)
      js_call(:fillJointRadii, joint_spaces, float32_array) == true
    end

    # Get hit test results
    # @param hit_test_source [AR::HitTestSource] The hit test source
    # @return [Array<AR::HitTestResult>]
    def hit_test_results(hit_test_source)
      js_results = js_call(:getHitTestResults, hit_test_source.js)
      return [] if js_results.nil?

      js_array_to_a(js_results).map { |r| AR::HitTestResult.new(r) }
    end
    alias get_hit_test_results hit_test_results

    # Get hit test results for transient input
    # @param hit_test_source [AR::TransientInputHitTestSource] The hit test source
    # @return [Array<AR::TransientInputHitTestResult>]
    def hit_test_results_for_transient_input(hit_test_source)
      js_results = js_call(:getHitTestResultsForTransientInput, hit_test_source.js)
      return [] if js_results.nil?

      js_array_to_a(js_results).map { |r| AR::TransientInputHitTestResult.new(r) }
    end
    alias get_hit_test_results_for_transient_input hit_test_results_for_transient_input

    # Create an anchor at a pose. This waits for a promise, so the frame is no
    # longer active when it returns.
    # @param pose [RigidTransform] The transform for the anchor
    # @param space [Space] The space for the anchor
    # @return [AR::Anchor]
    def create_anchor(pose, space)
      AR::Anchor.new(js_await(js_call(:createAnchor, pose, space)))
    end

    # Get tracked anchors
    # @return [Set<AR::Anchor>]
    def tracked_anchors
      AR::AnchorSet.new(js_prop(:trackedAnchors)).to_set
    end

    # Get the light estimate
    # @param light_probe [Lighting::Probe] The light probe
    # @return [Lighting::Estimate, nil]
    def light_estimate(light_probe)
      js_estimate = js_call(:getLightEstimate, light_probe.js)
      return nil if js_estimate.nil?

      Lighting::Estimate.new(js_estimate)
    end

    # Get depth information
    # @param view [View] The view to get depth for
    # @return [Depth::Information, nil]
    def depth_information(view)
      js_info = js_call(:getDepthInformation, view.js)
      return nil if js_info.nil?

      Depth::Information.wrap(js_info)
    end

    # Get image tracking results for this frame.
    # @return [Array<ImageTracking::Result>]
    def image_tracking_results
      js_results = js_call(:getImageTrackingResults)
      return [] if js_results.nil?

      js_array_to_a(js_results).map { |result| ImageTracking::Result.new(result) }
    end
    alias get_image_tracking_results image_tracking_results

    # Get marker tracking results for this frame.
    # @return [Array<MarkerTracking::Result>]
    def marker_tracking_results
      js_array_to_a(js_call(:getMarkerTrackingResults)).map { |result| MarkerTracking::Result.new(result) }
    end
    alias get_marker_tracking_results marker_tracking_results

    # Get detected planes for this frame.
    # @return [PlaneDetection::PlaneSet]
    def detected_planes
      PlaneDetection::PlaneSet.new(js_prop(:detectedPlanes))
    end

    # Get detected meshes for this frame.
    # @return [RealWorld::MeshSet]
    def detected_meshes
      RealWorld::MeshSet.new(js_prop(:detectedMeshes))
    end

    # Get body tracking data for this frame.
    # @return [Body::Body, nil]
    def body
      js_body = js_prop(:body)
      return nil if js_body.nil?

      Body::Body.new(js_body)
    end

    # Get expression tracking values for this frame.
    # @return [ExpressionTracking::Expressions, nil]
    def expressions
      js_expressions = js_prop(:expressions)
      return nil if js_expressions.nil?

      ExpressionTracking::Expressions.new(js_expressions)
    end

    # Check if this frame is still active
    # @return [Boolean]
    def active?
      @active
    end

    # Check if this is an animation frame. The frames of input events are not, and have no viewer pose.
    # @return [Boolean]
    def animation_frame?
      @animation_frame
    end

    # Mark the frame as inactive (called after callback completes)
    # @api private
    def mark_inactive!
      @active = false
    end

    protected

    def js_prop(...)
      super
    rescue InvalidStateError => e
      raise explain_expiry(e)
    end

    def js_call(...)
      super
    rescue InvalidStateError => e
      raise explain_expiry(e)
    end

    private

    # Which methods wait is not obvious from their names
    def explain_expiry(error)
      return error if active?

      InvalidStateError.new("#{error.message} A frame can only be used until its block returns or waits for the " \
                            "browser, e.g. in HitTestResult#create_anchor or HapticActuator#pulse")
    end

    def joint_matrices(js_spaces, base_space)
      transforms = js_new(:Float32Array, js_spaces[:length].to_i * 16)
      return nil unless js_call(:fillPoses, js_spaces, base_space, transforms) == true

      Interop.numbers(transforms, :Float32Array).each_slice(16)
    end
  end
end
