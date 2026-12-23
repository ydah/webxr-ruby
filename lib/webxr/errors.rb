# frozen_string_literal: true

module WebXR
  # Base error class for all WebXR-related errors
  class Error < StandardError
    # Convert an error thrown by JavaScript to the matching WebXR error
    # @param js_error [JS::Error]
    # @return [Error]
    # @api private
    def self.from_js(js_error)
      # JS::Error#message is a stack trace whose format differs between browsers,
      # and there is no public accessor for the original exception.
      exception = js_error.instance_variable_get(:@exception)
      return new(js_error.message) unless exception && exception.typeof == "object"

      name = exception[:name].to_s
      error_class = [NotSupportedError, SecurityError, InvalidStateError, NotAllowedError]
                    .find { |klass| klass.name == "WebXR::#{name}" }
      (error_class || Error).new("#{name}: #{exception[:message]}")
    end
  end

  # Raised when the requested feature is not supported by the browser or device
  class NotSupportedError < Error; end

  # Raised when a security policy prevents the operation
  class SecurityError < Error; end

  # Raised when an operation is performed in an invalid state
  class InvalidStateError < Error; end

  # Raised when the user or system denies the operation
  class NotAllowedError < Error; end
end
