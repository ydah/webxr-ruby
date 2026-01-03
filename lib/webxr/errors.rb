# frozen_string_literal: true

module WebXR
  # Base error class for all WebXR-related errors
  class Error < StandardError; end

  # Raised when the requested feature is not supported by the browser or device
  class NotSupportedError < Error; end

  # Raised when a security policy prevents the operation
  class SecurityError < Error; end

  # Raised when an operation is performed in an invalid state
  class InvalidStateError < Error; end

  # Raised when the user or system denies the operation
  class NotAllowedError < Error; end
end
