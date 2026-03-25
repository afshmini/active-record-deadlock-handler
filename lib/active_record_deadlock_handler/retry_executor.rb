# frozen_string_literal: true

module ActiveRecordDeadlockHandler
  module RetryExecutor
    RETRYABLE_ERRORS = [ActiveRecord::Deadlocked].freeze

    # Executes the given block, retrying on deadlock errors with exponential backoff.
    #
    # Thread-safe: all state (attempt counter, delay) is local to the call stack.
    #
    # @param config [Configuration]
    # @yieldreturn [Object] the return value of the block on success
    # @raise [ActiveRecord::Deadlocked] if max_retries is exhausted and reraise_after_exhaustion is true
    def self.run(config: ActiveRecordDeadlockHandler.configuration, &block)
      attempt = 0

      begin
        attempt += 1
        yield
      rescue *RETRYABLE_ERRORS => e
        Callbacks.run(exception: e, attempt: attempt, config: config)

        if attempt <= config.max_retries
          Logging.log("Deadlock detected, retrying...", exception: e, attempt: attempt, config: config)
          delay = Backoff.compute(attempt: attempt, config: config)
          sleep(delay)
          retry
        else
          Logging.log(
            "Deadlock detected, max retries (#{config.max_retries}) exhausted.",
            exception: e,
            attempt: attempt,
            config: config
          )
          raise if config.reraise_after_exhaustion
        end
      end
    end
  end
end
