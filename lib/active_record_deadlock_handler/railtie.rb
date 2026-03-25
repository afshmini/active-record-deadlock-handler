# frozen_string_literal: true

require "rails/railtie"

module ActiveRecordDeadlockHandler
  class Railtie < Rails::Railtie
    initializer "active_record_deadlock_handler.configure_active_record" do
      # Wait until ActiveRecord is fully loaded before patching.
      ActiveSupport.on_load(:active_record) do
        if ActiveRecordDeadlockHandler.configuration.auto_patch
          ActiveRecord::ConnectionAdapters::DatabaseStatements.prepend(
            ActiveRecordDeadlockHandler::ConnectionAdapterPatch
          )
        end
      end
    end
  end
end
