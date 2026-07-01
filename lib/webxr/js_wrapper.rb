# frozen_string_literal: true

module WebXR
  # Base class for wrapping JavaScript objects
  # Provides common utilities for JS interop via ruby.wasm
  class JSWrapper
    # @return [JS::Object] The wrapped JavaScript object
    attr_reader :js

    # @param js_object [JS::Object] The JavaScript object to wrap
    def initialize(js_object)
      @js = js_object
    end

    # Check if the wrapped JS object is nil/undefined
    # @return [Boolean]
    def nil?
      @js.nil?
    end

    protected

    # Safely get a JS property
    # @param name [String, Symbol] Property name
    # @return [JS::Object, nil]
    def js_prop(name)
      @js[name]
    end

    # Get a JS property as a Ruby String
    # @param name [String, Symbol] Property name
    # @return [String, nil]
    def js_string(name)
      val = @js[name]
      val.nil? ? nil : val.to_s
    end

    # Get a JS property as a Ruby Float
    # @param name [String, Symbol] Property name
    # @return [Float, nil]
    def js_float(name)
      val = @js[name]
      val.nil? ? nil : val.to_f
    end

    # Get a JS property as a Ruby Integer
    # @param name [String, Symbol] Property name
    # @return [Integer, nil]
    def js_int(name)
      val = @js[name]
      val.nil? ? nil : val.to_i
    end

    # Get a JS property as a Ruby Boolean
    # @param name [String, Symbol] Property name
    # @return [Boolean]
    def js_bool(name)
      !!@js[name]
    end

    # Call a JS method on the wrapped object
    # @param method [String, Symbol] Method name
    # @param args [Array] Arguments to pass
    # @return [JS::Object]
    def js_call(method, *args)
      @js.call(method, *args)
    end

    # Wait for a JS Promise and return the result
    # @param promise [JS::Object] A JavaScript Promise
    # @return [JS::Object] The resolved value
    def js_await(promise)
      JS.await(promise)
    end

    # Convert a Ruby Hash to a JS object
    # @param hash [Hash] Ruby hash to convert
    # @return [JS::Object]
    def to_js_object(hash)
      obj = JS.eval("({})")
      hash.each { |k, v| obj[k.to_s] = to_js_value(v) unless v.nil? }
      obj
    end

    # Convert a Ruby Array to a JS array
    # @param array [Array] Ruby array to convert
    # @return [JS::Object]
    def to_js_array(array)
      arr = JS.eval("[]")
      array.each { |item| arr.call(:push, to_js_value(item)) }
      arr
    end

    # Convert a JS array-like object to a Ruby Array
    # @param js_array [JS::Object] JavaScript array
    # @return [Array<JS::Object>]
    def js_array_to_a(js_array)
      return [] if js_array.nil?

      length = js_array[:length].to_i
      Array.new(length) { |i| js_array[i] }
    end

    # Create a DOMPointReadOnly from a hash
    # @param hash [Hash] Hash with :x, :y, :z, :w keys
    # @return [JS::Object]
    def create_dom_point(hash)
      JS.global[:DOMPointReadOnly].new(
        hash[:x] || 0,
        hash[:y] || 0,
        hash[:z] || 0,
        hash[:w] || 1
      )
    end

    def to_js_value(value)
      case value
      when JSWrapper
        value.js
      when Hash
        to_js_object(value)
      when Array
        to_js_array(value)
      else
        value
      end
    end
  end
end
