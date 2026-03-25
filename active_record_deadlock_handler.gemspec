# frozen_string_literal: true

require_relative "lib/active_record_deadlock_handler/version"

Gem::Specification.new do |spec|
  spec.name          = "active-record-deadlock-handler"
  spec.version       = ActiveRecordDeadlockHandler::VERSION
  spec.authors       = ["afshmini"]
  spec.email         = ["afshmini@gmail.com"]

  spec.summary       = "Automatic deadlock retry with exponential backoff for ActiveRecord"
  spec.description   = <<~DESC
    Transparently retries ActiveRecord transactions on ActiveRecord::Deadlocked errors
    (including PG::TRDeadlockDetected) with configurable exponential backoff and jitter.
    Provides hooks for custom callbacks, structured logging, and Rails initializer support.
  DESC
  spec.homepage      = "https://github.com/afshmini/active-record-deadlock-handler"
  spec.license       = "MIT"

  spec.required_ruby_version = ">= 2.7.0"

  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir.chdir(__dir__) do
    Dir["lib/**/*", "LICENSE", "README.md", "CHANGELOG.md"].select { |f| File.file?(f) }
  end

  spec.require_paths = ["lib"]

  spec.add_dependency "activerecord", ">= 5.2"

  spec.add_development_dependency "rake",    "~> 13.0"
  spec.add_development_dependency "rspec",   "~> 3.12"
  spec.add_development_dependency "sqlite3", ">= 1.4"
end
