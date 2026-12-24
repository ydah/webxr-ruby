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

      # Start an XR session.
      #
      # With a block, yields once the session is ready and then waits until the
      # session ends. If the block raises, the session is ended.
      # @param mode [String] The session mode ("inline", "immersive-vr", "immersive-ar")
      # @param reference_space_type [String] The reference space type, which is also
      #   added to the required features when it needs to be requested
      # @param required_features [Array<String>] Required features
      # @param options [Hash] Any other option of System#request_session
      # @yield [Session, ReferenceSpace] Sets up the session, e.g. starts the render loop
      # @return [Session]
      def start_session(mode, reference_space_type: ReferenceSpaceType::LOCAL_FLOOR,
                        required_features: [], **options)
        raise NotSupportedError, unavailable_message unless available?

        session = @xr_system.request_session(
          mode, required_features: required_features | features_for(reference_space_type), **options
        )
        @session = session
        session.on(:end) { clear_session(session) }

        begin
          @reference_space = session.request_reference_space(reference_space_type)
          return session unless block_given?

          yield session, @reference_space
        rescue Exception
          end_session
          raise
        end

        session.wait_until_end
        session
      end

      # End the current session
      # @return [void]
      def end_session
        session = @session
        return unless session

        session.end_session
        clear_session(session)
      end

      # Check if a session is currently active
      # @return [Boolean]
      def active?
        !@session.nil? && !@session.ended?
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
      def start_ar(reference_space_type: ReferenceSpaceType::LOCAL, **options, &block)
        start_session(SessionMode::IMMERSIVE_AR, reference_space_type: reference_space_type, **options, &block)
      end

      # Start an inline session
      # @param options [Hash] Session options
      # @yield [Session, ReferenceSpace] Optional block
      # @return [Session]
      def start_inline(reference_space_type: ReferenceSpaceType::VIEWER, **options, &block)
        start_session(SessionMode::INLINE, reference_space_type: reference_space_type, **options, &block)
      end

      private

      # Browsers hide WebXR from pages loaded over plain HTTP, e.g. from a computer in the local network
      def unavailable_message
        return "WebXR is only available in a browser, through ruby.wasm" unless defined?(JS)
        return "WebXR is not available: the page must be loaded over HTTPS or from localhost" if JS.global[:isSecureContext] == false

        "WebXR is not available in this browser"
      end

      # "viewer" is always available, and requesting it is redundant
      def features_for(reference_space_type)
        reference_space_type == ReferenceSpaceType::VIEWER ? [] : [reference_space_type]
      end

      def clear_session(session)
        return unless @session.equal?(session)

        @session = nil
        @reference_space = nil
      end
    end
  end
end
