# frozen_string_literal: true

module WebXR
  # XRViewerPose - The pose of the user's head/viewer
  # Contains one or more views (eyes) for rendering
  class ViewerPose < Pose
    # @param js_viewer_pose [JS::Object] The XRViewerPose JavaScript object
    def initialize(js_viewer_pose)
      super(js_viewer_pose)
    end

    # Get all views (typically one per eye)
    # @return [Array<View>]
    def views
      @views ||= js_array_to_a(js_prop(:views)).map { |v| View.new(v) }.freeze
    end

    # Get the left eye view
    # @return [View, nil]
    def left_view
      views.find(&:left?)
    end

    # Get the right eye view
    # @return [View, nil]
    def right_view
      views.find(&:right?)
    end

    # Iterate over each view
    # @yield [View] Each view
    # @return [void]
    def each_view(&block)
      views.each(&block)
    end
  end
end
