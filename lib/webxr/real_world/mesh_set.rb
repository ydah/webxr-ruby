# frozen_string_literal: true

require "set"

module WebXR
  module RealWorld
    # XRMeshSet - Set-like collection of detected meshes.
    class MeshSet < JSWrapper
      include Enumerable

      # @return [Integer]
      def size
        return 0 if @js.nil?

        js_int(:size) || to_set.size
      end
      alias length size

      # @yield [Mesh]
      # @return [Enumerator, void]
      def each(&block)
        return enum_for(:each) unless block_given?
        return if @js.nil?

        @js.call(:forEach, ->(js_mesh) { yield Mesh.new(js_mesh) })
      end

      # @return [Set<Mesh>]
      def to_set
        meshes = Set.new
        each { |mesh| meshes << mesh }
        meshes
      end
    end
  end
end
