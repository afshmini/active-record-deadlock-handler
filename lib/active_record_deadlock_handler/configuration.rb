# frozen_string_literal: true

module ActiveRecordDeadlockHandler
  class Configuration
    DEFAULTS = {
      max_retries:             3,
      base_delay:              0.1,
      max_delay:               5.0,
      jitter_factor:           0.25,
      backoff_multiplier:      2.0,
      logger:                  nil,
      log_level:               :warn,
      auto_patch:              true,
      reraise_after_exhaustion: true
    }.freeze

    attr_accessor(*DEFAULTS.keys)

    def initialize
      DEFAULTS.each { |k, v| public_send(:"#{k}=", v) }
    end

    def validate!
      raise ArgumentError, "max_retries must be >= 0" unless max_retries >= 0
      raise ArgumentError, "base_delay must be > 0"   unless base_delay > 0
      raise ArgumentError, "max_delay must be >= base_delay" unless max_delay >= base_delay
      raise ArgumentError, "jitter_factor must be between 0 and 1" unless (0.0..1.0).cover?(jitter_factor)
      raise ArgumentError, "backoff_multiplier must be >= 1" unless backoff_multiplier >= 1
      raise ArgumentError, "log_level must be a symbol" unless log_level.is_a?(Symbol)
    end
  end
end
