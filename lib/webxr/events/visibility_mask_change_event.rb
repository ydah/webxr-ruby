# frozen_string_literal: true

module WebXR
  # XRVisibilityMaskChangeEvent - Event fired when visibility mask geometry changes
  class VisibilityMaskChangeEvent < SessionEvent
    # @return [String, nil]
    def eye
      js_string(:eye)
    end

    # @return [Integer, nil]
    def index
      js_int(:index)
    end

    # @return [Array<Hash>]
    def vertices
      js_array_to_a(js_prop(:vertices)).map do |point|
        {
          x: point[:x].to_f,
          y: point[:y].to_f,
          z: point[:z].to_f,
          w: point[:w].to_f
        }
      end
    end

    # @return [Array<Integer>]
    def indices
      js_array_to_a(js_prop(:indices)).map(&:to_i)
    end

    # @return [View, nil]
    def view
      js_view = js_prop(:view)
      return nil if js_view.nil?

      View.new(js_view)
    end
  end
end
