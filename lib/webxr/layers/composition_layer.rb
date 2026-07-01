# frozen_string_literal: true

module WebXR
  # XRCompositionLayer - Base class for WebXR Layers API composition layers
  class CompositionLayer < Layer
    # @param js_layer [JS::Object] The XRCompositionLayer JavaScript object
    def initialize(js_layer)
      super(js_layer)
      @redraw_callbacks = []
      @redraw_js_callback = nil
    end

    # @return [String, nil]
    def layout
      js_string(:layout)
    end

    # @return [Boolean]
    def blend_texture_source_alpha?
      js_bool(:blendTextureSourceAlpha)
    end

    # @param value [Boolean]
    # @return [void]
    def blend_texture_source_alpha=(value)
      @js[:blendTextureSourceAlpha] = value
    end

    # @return [Boolean]
    def force_mono_presentation?
      js_bool(:forceMonoPresentation)
    end

    # @param value [Boolean]
    # @return [void]
    def force_mono_presentation=(value)
      @js[:forceMonoPresentation] = value
    end

    # @return [Float, nil]
    def opacity
      js_float(:opacity)
    end

    # @param value [Float]
    # @return [void]
    def opacity=(value)
      @js[:opacity] = value
    end

    # @return [Integer, nil]
    def mip_levels
      js_int(:mipLevels)
    end

    # @return [String, nil]
    def quality
      js_string(:quality)
    end

    # @param value [String]
    # @return [void]
    def quality=(value)
      @js[:quality] = value
    end

    # @return [Boolean]
    def chromatic_aberration_correction?
      js_bool(:chromaticAberrationCorrection)
    end

    # @return [Float, nil]
    def fixed_foveation
      js_float(:fixedFoveation)
    end

    # @param value [Float, nil]
    # @return [void]
    def fixed_foveation=(value)
      @js[:fixedFoveation] = value
    end

    # @return [Boolean]
    def needs_redraw?
      js_bool(:needsRedraw)
    end

    # Register a redraw event handler.
    # @yield [LayerEvent]
    # @return [Proc, nil]
    def on_redraw(&block)
      return nil unless block_given?

      @redraw_callbacks << block
      setup_redraw_listener if @redraw_callbacks.size == 1
      block
    end

    # Remove a redraw handler.
    # @param callback [Proc, nil]
    # @return [void]
    def off_redraw(callback = nil)
      if callback
        @redraw_callbacks.delete(callback)
      else
        @redraw_callbacks.clear
      end

      teardown_redraw_listener if @redraw_callbacks.empty?
    end

    # Set the raw onredraw event handler property.
    # @param callback [Object]
    # @return [void]
    def on_redraw=(callback)
      @js[:onredraw] = callback
    end

    # Destroy the layer.
    # @return [void]
    def destroy
      js_call(:destroy)
    end

    private

    def setup_redraw_listener
      callback = ->(js_event) { dispatch_redraw(js_event) }
      js_callback = JS.eval("(function(event) { return $callback.call(event); })")
      js_call(:addEventListener, "redraw", js_callback)
      @redraw_js_callback = js_callback
    end

    def teardown_redraw_listener
      return if @redraw_js_callback.nil?

      js_call(:removeEventListener, "redraw", @redraw_js_callback)
      @redraw_js_callback = nil
    end

    def dispatch_redraw(js_event)
      event = LayerEvent.new(js_event)
      @redraw_callbacks.each { |callback| callback.call(event) }
    end
  end
end
