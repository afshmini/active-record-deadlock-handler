# frozen_string_literal: true

require "active_record"
require_relative "active_record_deadlock_handler/version"
require_relative "active_record_deadlock_handler/configuration"
require_relative "active_record_deadlock_handler/backoff"
require_relative "active_record_deadlock_handler/callbacks"
require_relative "active_record_deadlock_handler/logging"
require_relative "active_record_deadlock_handler/retry_executor"
require_relative "active_record_deadlock_handler/connection_adapter_patch"
require_relative "active_record_deadlock_handler/railtie" if defined?(Rails::Railtie)

module ActiveRecordDeadlockHandler
  class Error < StandardError; end

  @configuration       = Configuration.new
  @configuration_mutex = Mutex.new

  class << self
    # Configure the gem. Should be called once from an initializer.
    #
    # @example
    #   ActiveRecordDeadlockHandler.configure do |config|
    #     config.max_retries   = 5
    #     config.base_delay    = 0.05
    #     config.log_level     = :warn
    #   end
    def configure
      @configuration_mutex.synchronize do
        yield @configuration
        @configuration.validate!
      end
    end

    def configuration
      @configuration
    end

    # Register a callback invoked on every deadlock detection.
    #
    # @example
    #   ActiveRecordDeadlockHandler.on_deadlock do |exception:, attempt:, **|
    #     Sentry.capture_exception(exception, extra: { retry_attempt: attempt })
    #   end
    def on_deadlock(&block)
      Callbacks.register(&block)
    end

    # Opt-in wrapper for use without Rails or when auto_patch is disabled.
    #
    # @example
    #   ActiveRecordDeadlockHandler.with_retry { User.find_or_create_by!(email: email) }
    def with_retry(config: configuration, &block)
      RetryExecutor.run(config: config, &block)
    end

    # Resets configuration to defaults. Primarily useful in tests.
    def reset_configuration!
      @configuration_mutex.synchronize do
        @configuration = Configuration.new
      end
    end
  end
end
