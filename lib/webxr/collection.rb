# frozen_string_literal: true

module WebXR
  # Enumerable for wrappers of JS collections.
  #
  # Leaving a Ruby-defined #each early leaks about 24 KB in ruby.wasm with Ruby 3.4, so the
  # methods that may stop early run on an Array.
  # @api private
  module Collection
    include Enumerable

    %i[all? any? detect find find_index first include? member? none? one? take take_while].each do |name|
      define_method(name) { |*args, &block| entries.public_send(name, *args, &block) }
    end
  end
end
