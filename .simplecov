# frozen_string_literal: true

# In a bin/parallel-rspec run, worker 1 waits this many seconds for the
# coverage of the other workers. When the time is up, SimpleCov skips the
# coverage floor, so the time must be longer than the difference between the
# fastest and the slowest worker.
SimpleCov.parallel_wait_timeout 300
