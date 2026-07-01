# frozen_string_literal: true

module WebXR
  module Lighting
    # XRLightEstimate - Estimated scene lighting
    class Estimate < JSWrapper
      # @param js_estimate [JS::Object] The XRLightEstimate JavaScript object
      def initialize(js_estimate)
        super(js_estimate)
      end

      # @return [Array<Float>]
      def spherical_harmonics_coefficients
        js_array = js_prop(:sphericalHarmonicsCoefficients)
        js_array_to_a(js_array).map(&:to_f)
      end

      # @return [Hash, nil]
      def primary_light_direction
        point_to_hash(js_prop(:primaryLightDirection))
      end

      # @return [Hash, nil]
      def primary_light_intensity
        point_to_hash(js_prop(:primaryLightIntensity))
      end

      private

      def point_to_hash(point)
        return nil if point.nil?

        {
          x: point[:x].to_f,
          y: point[:y].to_f,
          z: point[:z].to_f,
          w: point[:w].to_f
        }
      end
    end
  end
end
