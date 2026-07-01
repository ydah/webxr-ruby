# frozen_string_literal: true

module WebXR
  module ExpressionTracking
    # XRExpressions - Expression confidence values for the current frame.
    class Expressions < JSWrapper
      include Enumerable

      # @return [Integer]
      def size
        js_int(:size) || Expression::ALL.length
      end
      alias length size

      # @param expression [String, Symbol]
      # @return [Float, nil]
      def [](expression)
        value = js_call(:get, expression.to_s)
        value.nil? ? nil : value.to_f
      end
      alias get []

      # @yield [String, Float]
      # @return [Enumerator, void]
      def each(&block)
        return enum_for(:each) unless block_given?

        Expression::ALL.each do |expression|
          value = self[expression]
          yield expression, value unless value.nil?
        end
      end

      # @return [Hash{String=>Float}]
      def to_h
        each.each_with_object({}) { |(expression, value), hash| hash[expression] = value }
      end
    end
  end
end
