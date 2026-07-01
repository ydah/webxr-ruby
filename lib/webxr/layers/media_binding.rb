# frozen_string_literal: true

module WebXR
  # XRMediaBinding - Creates media-backed composition layers
  class MediaBinding < JSWrapper
    # @param session [Session] The XR session
    def initialize(session)
      super(JS.global[:XRMediaBinding].new(session.js))
    end

    # Create a media-backed quad layer.
    # @param media [JS::Object] HTML media element
    # @return [QuadLayer]
    def create_quad_layer(media, **options)
      QuadLayer.new(js_call(:createQuadLayer, media, to_media_options(options)))
    end

    # Create a media-backed cylinder layer.
    # @param media [JS::Object] HTML media element
    # @return [CylinderLayer]
    def create_cylinder_layer(media, **options)
      CylinderLayer.new(js_call(:createCylinderLayer, media, to_media_options(options)))
    end

    # Create a media-backed equirectangular layer.
    # @param media [JS::Object] HTML media element
    # @return [EquirectLayer]
    def create_equirect_layer(media, **options)
      EquirectLayer.new(js_call(:createEquirectLayer, media, to_media_options(options)))
    end

    private

    def to_media_options(options)
      js_options = JS.eval("({})")
      options.each do |key, value|
        js_options[camelize_option(key)] = to_js_value(value) unless value.nil?
      end
      js_options
    end

    def camelize_option(key)
      key.to_s.gsub(/_([a-z])/) { Regexp.last_match(1).upcase }
    end
  end
end
