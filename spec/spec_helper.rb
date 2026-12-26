# frozen_string_literal: true

# Coverage adds about 20% CPU time to a run, so a local run leaves it out. CI
# sets CI. For a local report, set COVERAGE=1.
if ENV["CI"] || ENV["COVERAGE"]
  require "simplecov"
  SimpleCov.start "rails" do
    enable_coverage :branch
    add_filter %w[/spec/ /config/ /db/ /vendor/]

    # Only the full CI run enforces the floor. A local run of one spec file
    # covers a small part of the app and would always fail it.
    minimum_coverage line: 90, branch: 77 if ENV["CI"]

    # In bin/ci-rspec, worker 1 waits this many seconds for the coverage of the
    # other workers. When the time is up, SimpleCov skips the floor.
    parallel_wait_timeout 300
  end
end

RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.shared_context_metadata_behavior = :apply_to_host_groups
  config.filter_run_when_matching :focus
  config.disable_monkey_patching!
  config.warnings = true
  config.order = :random

  # Keeps the result of each example, so --only-failures and --next-failure
  # work after a failed run.
  config.example_status_persistence_file_path = "tmp/rspec_examples.txt"
  Kernel.srand config.seed
end
