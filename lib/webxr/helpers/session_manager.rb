# frozen_string_literal: true

module WebXR
  module Helpers
    # SessionManager - Simplifies XR session lifecycle management
    class SessionManager
      # @return [Session, nil] The current session
      attr_reader :session

      # @return [ReferenceSpace, nil] The current reference space
      attr_reader :reference_space

      def initialize
        @session = nil
        @reference_space = nil
        @xr_system = System.instance
      end

      # Check if WebXR is available
      # @return [Boolean]
      def available?
        !@xr_system.nil?
      end

      # Check if a session mode is supported
      # @param mode [String] The session mode to check
      # @return [Boolean]
      def supports?(mode)
        return false unless available?

        @xr_system.session_supported?(mode)
      end

      # Start an XR session
      # @param mode [String] The session mode ("inline", "immersive-vr", "immersive-ar")
      # @param reference_space_type [String] The reference space type
      # @param required_features [Array<String>] Required features
      # @param optional_features [Array<String>] Optional features
      # @yield [Session, ReferenceSpace] Optional block for auto-cleanup
      # @return [Session]
      def start_session(mode, reference_space_type: ReferenceSpaceType::LOCAL_FLOOR,
                        required_features: [], optional_features: [])
        raise NotSupportedError, "WebXR not available" unless available?

        @session = @xr_system.request_session(
          mode,
          required_features: required_features,
          optional_features: optional_features
        )

        @reference_space = @session.request_reference_space(reference_space_type)

        if block_given?
          begin
            yield @session, @reference_space
          ensure
            end_session
          end
        end

        @session
      end

      # End the current session
      # @return [void]
      def end_session
        @session&.end_session
        @session = nil
        @reference_space = nil
      end

      # Check if a session is currently active
      # @return [Boolean]
      def active?
        @session && !@session.ended?
      end

      # Start an immersive VR session
      # @param options [Hash] Session options
      # @yield [Session, ReferenceSpace] Optional block
      # @return [Session]
      def start_vr(**options, &block)
        start_session(SessionMode::IMMERSIVE_VR, **options, &block)
      end

      # Start an immersive AR session
      # @param options [Hash] Session options
      # @yield [Session, ReferenceSpace] Optional block
      # @return [Session]
      def start_ar(**options, &block)
        options[:reference_space_type] ||= ReferenceSpaceType::LOCAL
        start_session(SessionMode::IMMERSIVE_AR, **options, &block)
      end

      # Start an inline session
      # @param options [Hash] Session options
      # @yield [Session, ReferenceSpace] Optional block
      # @return [Session]
      def start_inline(**options, &block)
        options[:reference_space_type] ||= ReferenceSpaceType::VIEWER
        start_session(SessionMode::INLINE, **options, &block)
      end
    end
  end
end
