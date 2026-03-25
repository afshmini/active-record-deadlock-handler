# frozen_string_literal: true

module ActiveRecordDeadlockHandler
  # Prepended into ActiveRecord::ConnectionAdapters::DatabaseStatements to wrap
  # every top-level transaction with deadlock retry logic.
  module ConnectionAdapterPatch
    # Wraps transaction with retry logic only at the outermost transaction level.
    #
    # Nested transactions (savepoints) are NOT wrapped individually — when a deadlock
    # kills a transaction, the entire outer transaction is invalidated. Retrying only
    # a savepoint inside a dead transaction would corrupt state. The outer retry loop
    # handles the full re-execution.
    def transaction(**options, &block)
      # open_transactions > 0 means we're already inside a real transaction.
      # Let it pass through; the outermost call's retry loop covers everything.
      return super(**options, &block) if open_transactions > 0

      RetryExecutor.run(config: ActiveRecordDeadlockHandler.configuration) do
        super(**options, &block)
      end
    end
  end
end
