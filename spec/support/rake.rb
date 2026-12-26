# frozen_string_literal: true

require "rake"

module RakeTaskHelpers
  def run_task(name, *args)
    task = Rake::Task[name]
    task.reenable
    task.invoke(*args)
  end
end

RSpec.configure do |config|
  config.include RakeTaskHelpers, file_path: %r{spec/tasks/}

  config.before(:context, file_path: %r{spec/tasks/}) do
    Rails.application.load_tasks if Rake::Task.tasks.empty?
  end
end
