# frozen_string_literal: true

module ActiveRecordDeadlockHandler
  module Logging
    def self.log(message, exception:, attempt:, config:)
      logger = resolve_logger(config)
      return unless logger

      error_summary = exception.message.lines.first&.strip
      full_message  = "[ActiveRecordDeadlockHandler] #{message} " \
                      "(attempt=#{attempt}, error=#{exception.class}: #{error_summary})"

      logger.public_send(config.log_level, full_message)
    end

    def self.resolve_logger(config)
      config.logger || (defined?(ActiveRecord::Base) && ActiveRecord::Base.logger)
    end
    private_class_method :resolve_logger
  end
end
