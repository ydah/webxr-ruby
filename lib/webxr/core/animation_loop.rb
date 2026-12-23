# frozen_string_literal: true

module WebXR
  # A running Session#each_frame loop
  class AnimationLoop
    # @param session [Session]
    def initialize(session)
      @session = session
      @stopped = false
    end

    # Stop calling the block from the next frame on
    # @return [void]
    def stop
      @stopped = true
      nil
    end

    # @return [Boolean]
    def running?
      !@stopped && !@session.ended?
    end
  end
end
