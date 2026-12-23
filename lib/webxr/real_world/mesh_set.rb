# frozen_string_literal: true

module WebXR
  module RealWorld
    # XRMeshSet - Set-like collection of detected meshes.
    class MeshSet < JSSet
      private

      def wrap_item(js_mesh)
        Mesh.new(js_mesh)
      end
    end
  end
end
