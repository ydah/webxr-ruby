# frozen_string_literal: true

module WebXR
  # XRGPUBinding - WebGPU-backed WebXR layer binding.
  class GPUBinding < JSWrapper
    # @param session [Session]
    # @param device [JS::Object] GPUDevice
    def initialize(session, device)
      js_binding = JS.global[:XRGPUBinding].new(session.js, device)
      super(js_binding)
      @device = device
    end

    # @return [Float]
    def native_projection_scale_factor
      js_float(:nativeProjectionScaleFactor) || 1.0
    end

    # @return [Boolean]
    def uses_depth_values?
      js_bool(:usesDepthValues)
    end

    # @return [ProjectionLayer]
    def create_projection_layer(**options)
      ProjectionLayer.new(js_call(:createProjectionLayer, to_layer_options(options)))
    end

    # @return [QuadLayer]
    def create_quad_layer(**options)
      QuadLayer.new(js_call(:createQuadLayer, to_layer_options(options)))
    end

    # @return [CylinderLayer]
    def create_cylinder_layer(**options)
      CylinderLayer.new(js_call(:createCylinderLayer, to_layer_options(options)))
    end

    # @return [EquirectLayer]
    def create_equirect_layer(**options)
      EquirectLayer.new(js_call(:createEquirectLayer, to_layer_options(options)))
    end

    # @return [CubeLayer]
    def create_cube_layer(**options)
      CubeLayer.new(js_call(:createCubeLayer, to_layer_options(options)))
    end

    # @return [GPUSubImage]
    def sub_image(layer, frame, eye = Eye::NONE)
      GPUSubImage.new(js_call(:getSubImage, layer.js, frame.js, eye))
    end

    # @return [GPUSubImage]
    def view_sub_image(layer, view)
      GPUSubImage.new(js_call(:getViewSubImage, layer.js, view.js))
    end

    # @return [String, nil]
    def preferred_color_format
      js_call(:getPreferredColorFormat)&.to_s
    end
    alias get_preferred_color_format preferred_color_format

    private

    def to_layer_options(options)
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
