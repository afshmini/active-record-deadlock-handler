# frozen_string_literal: true

module ActiveRecordDeadlockHandler
  module Callbacks
    LOCK = Mutex.new
    private_constant :LOCK

    @handlers = []

    class << self
      # Register a callback to be invoked on each deadlock detection.
      #
      # @yieldparam exception [ActiveRecord::Deadlocked] the deadlock error
      # @yieldparam attempt [Integer] which retry attempt triggered this (1-indexed)
      # @yieldparam config [Configuration]
      def register(&block)
        raise ArgumentError, "block required" unless block

        LOCK.synchronize { @handlers << block }
      end

      def clear
        LOCK.synchronize { @handlers.clear }
      end

      # Invokes all registered callbacks with deadlock context.
      # Runs outside the lock so slow callbacks don't block registration.
      def run(exception:, attempt:, config:)
        handlers = LOCK.synchronize { @handlers.dup }
        handlers.each do |handler|
          handler.call(exception: exception, attempt: attempt, config: config)
        rescue StandardError => e
          warn "[ActiveRecordDeadlockHandler] Callback raised an error: #{e.class}: #{e.message}"
        end
      end
    end
  end
end
