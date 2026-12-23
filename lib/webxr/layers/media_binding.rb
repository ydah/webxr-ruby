# frozen_string_literal: true

module WebXR
  # XRMediaBinding - Creates media-backed composition layers
  #
  # Options are the members of the init dictionaries of the specification in snake_case. All layers need
  # space, and accept layout ("mono"), invert_stereo (false) and allow_synthetic_stereo (false).
  # Defaults are in parentheses.
  # @see https://www.w3.org/TR/webxrlayers-1/
  class MediaBinding < JSWrapper
    # @param session [Session] The XR session
    def initialize(session)
      super(js_new(:XRMediaBinding, session))
      @session = session
    end

    # Create a media-backed quad layer.
    # @param media [JS::Object] HTML media element
    # @param options [Hash] The common options, and transform, width and height in meters
    # @return [QuadLayer]
    def create_quad_layer(media, **options)
      QuadLayer.new(js_call(:createQuadLayer, media, to_js_object(options)), @session)
    end

    # Create a media-backed cylinder layer.
    # @param media [JS::Object] HTML media element
    # @param options [Hash] The common options, and transform, radius (2.0) in meters,
    #   central_angle (0.78539) in radians and aspect_ratio
    # @return [CylinderLayer]
    def create_cylinder_layer(media, **options)
      CylinderLayer.new(js_call(:createCylinderLayer, media, to_js_object(options)), @session)
    end

    # Create a media-backed equirectangular layer.
    # @param media [JS::Object] HTML media element
    # @param options [Hash] The common options, and transform, radius (0, infinitely far away) in meters,
    #   and central_horizontal_angle (6.28318), upper_vertical_angle (1.570795) and
    #   lower_vertical_angle (-1.570795) in radians
    # @return [EquirectLayer]
    def create_equirect_layer(media, **options)
      EquirectLayer.new(js_call(:createEquirectLayer, media, to_js_object(options)), @session)
    end

    # Create a media-backed fisheye layer.
    # @param media [JS::Object] HTML video element
    # @param lens [Hash] Lens parameters, e.g. { model: "equidistant", field_of_view: Math::PI }
    # @param options [Hash] The common options, and transform, right_lens and visible_field_of_view
    # @return [FisheyeLayer]
    def create_fisheye_layer(media, lens:, **options)
      FisheyeLayer.new(js_call(:createFisheyeLayer, media, to_js_object(lens:, **options)), @session)
    end
  end
end
