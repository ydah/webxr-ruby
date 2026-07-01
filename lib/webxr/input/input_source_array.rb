# frozen_string_literal: true

module WebXR
  # XRInputSourceArray - Collection of input sources
  class InputSourceArray < JSWrapper
    include Enumerable

    # @param js_array [JS::Object] The XRInputSourceArray JavaScript object
    def initialize(js_array)
      super(js_array || JS.eval("[]"))
    end

    # Iterate over each input source
    # @yield [InputSource] Each input source
    # @return [Enumerator, void]
    def each(&block)
      return enum_for(:each) unless block_given?

      length.times do |i|
        yield self[i]
      end
    end

    # Get an input source by index
    # @param index [Integer] The index
    # @return [InputSource, nil]
    def [](index)
      js_source = @js[index]
      return nil if js_source.nil?

      InputSource.new(js_source)
    end

    # Get the number of input sources
    # @return [Integer]
    def length
      js_int(:length) || 0
    end
    alias size length

    # Check if the array is empty
    # @return [Boolean]
    def empty?
      length.zero?
    end

    # Get the first input source
    # @return [InputSource, nil]
    def first
      self[0]
    end

    # Get the last input source
    # @return [InputSource, nil]
    def last
      return nil if empty?

      self[length - 1]
    end

    # Find input sources by handedness
    # @param handedness [String] "left", "right", or "none"
    # @return [Array<InputSource>]
    def by_handedness(handedness)
      select { |source| source.handedness == handedness }
    end

    # Get the left controller
    # @return [InputSource, nil]
    def left
      find(&:left?)
    end

    # Get the right controller
    # @return [InputSource, nil]
    def right
      find(&:right?)
    end

    # Get all tracked pointer inputs
    # @return [Array<InputSource>]
    def tracked_pointers
      select(&:tracked_pointer?)
    end
  end
end
