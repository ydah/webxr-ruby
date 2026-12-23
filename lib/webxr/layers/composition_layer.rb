# frozen_string_literal: true

module WebXR
  # XRCompositionLayer - Base class for WebXR Layers API composition layers
  class CompositionLayer < Layer
    include EventTarget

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
      js_set(:blendTextureSourceAlpha, value)
    end

    # @return [Boolean]
    def force_mono_presentation?
      js_bool(:forceMonoPresentation)
    end

    # @param value [Boolean]
    # @return [void]
    def force_mono_presentation=(value)
      js_set(:forceMonoPresentation, value)
    end

    # @return [Float, nil]
    def opacity
      js_float(:opacity)
    end

    # @param value [Float]
    # @return [void]
    def opacity=(value)
      js_set(:opacity, value)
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
      js_set(:quality, value)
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
      js_set(:fixedFoveation, value)
    end

    # @return [Boolean]
    def needs_redraw?
      js_bool(:needsRedraw)
    end

    # Register a redraw event handler.
    # @yield [LayerEvent]
    # @return [Proc, nil]
    def on_redraw(&block)
      remove_listeners_with(@session)
      add_listener("redraw", block) { |js_event| LayerEvent.new(js_event) }
    end

    # Remove a redraw handler.
    # @param callback [Proc, nil]
    # @return [void]
    def off_redraw(callback = nil)
      remove_listener("redraw", callback)
    end

    # Set the onredraw event handler property, replacing the previous one.
    # @param callback [Proc, JS::Object, nil] A Proc receives a LayerEvent
    # @return [void]
    def on_redraw=(callback)
      remove_listeners_with(@session) if callback
      callback = Interop.callback(&callback << LayerEvent.method(:new)) if Proc === callback
      js_set(:onredraw, callback)
      Interop.release(@redraw_function)
      @redraw_function = callback
    end

    # Destroy the layer and remove its redraw handlers.
    # @return [void]
    def destroy
      js_call(:destroy)
      remove_all_listeners
      @session.off(:end, @remove_listeners) if @remove_listeners && @session
    end

    private

    def remove_all_listeners
      super
      self.on_redraw = nil
    end
  end
end
