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
        js_floats(:sphericalHarmonicsCoefficients)
      end

      # @return [Hash, nil]
      def primary_light_direction
        js_point(:primaryLightDirection)
      end

      # @return [Hash, nil]
      def primary_light_intensity
        js_point(:primaryLightIntensity)
      end
    end
  end
end
