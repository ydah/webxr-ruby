# frozen_string_literal: true

require "set"

module WebXR
  # XRFrame - Represents a single frame of an XR session
  # Contains pose and timing information for rendering
  class Frame < JSWrapper
    # @param js_frame [JS::Object] The XRFrame JavaScript object
    def initialize(js_frame)
      super(js_frame)
      @active = true
      @animation_frame = true
    end

    # Get the session this frame belongs to
    # @return [Session]
    def session
      Session.new(js_prop(:session))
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
    # @param hand [Hand::Hand] The hand object
    # @param base_space [Space] The base reference space
    # @param joint_spaces [Array<Hand::JointSpace>] Array of joint spaces
    # @param float32_array [JS::Object] Float32Array to fill
    # @return [Boolean] True if all poses were filled
    def fill_joint_poses(hand, base_space, joint_spaces, float32_array)
      js_call(:fillJointPoses, joint_spaces.map(&:js), base_space.js, float32_array)
    end

    # Fill a transform array from poses
    # @param poses [Array<Pose>] Array of poses
    # @param float32_array [JS::Object] Float32Array to fill
    # @return [Boolean] True if all transforms were filled
    def fill_poses(spaces, base_space_or_float32_array, float32_array = nil)
      js_spaces = spaces.map(&:js)

      if float32_array.nil?
        js_call(:fillPoses, js_spaces, base_space_or_float32_array)
      else
        js_call(:fillPoses, js_spaces, base_space_or_float32_array.js, float32_array)
      end
    end

    # Fill joint radii for an entire hand.
    # @param joint_spaces [Array<Hand::JointSpace>] Array of joint spaces
    # @param float32_array [JS::Object] Float32Array to fill
    # @return [Boolean] True if all radii were filled
    def fill_joint_radii(joint_spaces, float32_array)
      js_call(:fillJointRadii, joint_spaces.map(&:js), float32_array)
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

    # Create an anchor at a pose
    # @param pose [RigidTransform] The transform for the anchor
    # @param space [Space] The space for the anchor
    # @return [AR::Anchor]
    def create_anchor(pose, space)
      promise = js_call(:createAnchor, pose.js, space.js)
      js_anchor = js_await(promise)
      AR::Anchor.new(js_anchor)
    end

    # Get tracked anchors
    # @return [Set<AR::Anchor>]
    def tracked_anchors
      js_anchors = js_prop(:trackedAnchors)
      return Set.new if js_anchors.nil?

      anchors = Set.new
      js_anchors.call(:forEach, ->(js_anchor) { anchors << AR::Anchor.new(js_anchor) })
      anchors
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

    # Check if this is an animation frame
    # @return [Boolean]
    def animation_frame?
      @animation_frame
    end

    # Mark the frame as inactive (called after callback completes)
    # @api private
    def mark_inactive!
      @active = false
    end
  end
end
