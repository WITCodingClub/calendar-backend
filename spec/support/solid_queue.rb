# frozen_string_literal: true

# The :test adapter gives a job no batch. Tag an example with
# `solid_queue: SomeJob` to send the jobs of that class to the Solid Queue
# tables, as in production.
RSpec.configure do |config|
  config.before(:each, :solid_queue) do |example|
    job_class = example.metadata[:solid_queue]
    @previous_queue_adapter = job_class.queue_adapter
    job_class.queue_adapter = :solid_queue
  end

  config.after(:each, :solid_queue) do |example|
    example.metadata[:solid_queue].queue_adapter = @previous_queue_adapter
  end
end
