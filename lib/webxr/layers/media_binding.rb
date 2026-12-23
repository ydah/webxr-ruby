# frozen_string_literal: true

module WebXR
  # XRMediaBinding - Creates media-backed composition layers
  class MediaBinding < JSWrapper
    # @param session [Session] The XR session
    def initialize(session)
      super(js_new(:XRMediaBinding, session))
    end

    # Create a media-backed quad layer.
    # @param media [JS::Object] HTML media element
    # @return [QuadLayer]
    def create_quad_layer(media, **options)
      QuadLayer.new(js_call(:createQuadLayer, media, to_js_object(options)))
    end

    # Create a media-backed cylinder layer.
    # @param media [JS::Object] HTML media element
    # @return [CylinderLayer]
    def create_cylinder_layer(media, **options)
      CylinderLayer.new(js_call(:createCylinderLayer, media, to_js_object(options)))
    end

    # Create a media-backed equirectangular layer.
    # @param media [JS::Object] HTML media element
    # @return [EquirectLayer]
    def create_equirect_layer(media, **options)
      EquirectLayer.new(js_call(:createEquirectLayer, media, to_js_object(options)))
    end
  end
end
