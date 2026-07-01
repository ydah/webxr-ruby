# frozen_string_literal: true

require "set"

module WebXR
  module PlaneDetection
    # XRPlaneSet - Set-like collection of detected planes.
    class PlaneSet < JSWrapper
      include Enumerable

      # @return [Integer]
      def size
        return 0 if @js.nil?

        js_int(:size) || to_set.size
      end
      alias length size

      # @yield [Plane]
      # @return [Enumerator, void]
      def each(&block)
        return enum_for(:each) unless block_given?
        return if @js.nil?

        @js.call(:forEach, ->(js_plane) { yield Plane.new(js_plane) })
      end

      # @return [Set<Plane>]
      def to_set
        planes = Set.new
        each { |plane| planes << plane }
        planes
      end
    end
  end
end
