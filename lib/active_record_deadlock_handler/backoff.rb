# frozen_string_literal: true

module ActiveRecordDeadlockHandler
  module Backoff
    # Computes sleep duration for a given retry attempt using exponential backoff with jitter.
    #
    # Formula: min(base_delay * multiplier^(attempt-1), max_delay) + jitter
    # Jitter is a random fraction of the computed exponential delay to reduce thundering herd.
    #
    # @param attempt [Integer] 1-indexed retry attempt number
    # @param config [Configuration]
    # @return [Float] seconds to sleep
    def self.compute(attempt:, config:)
      exponential = [config.base_delay * (config.backoff_multiplier**(attempt - 1)), config.max_delay].min
      jitter = exponential * config.jitter_factor * rand
      exponential + jitter
    end
  end
end
