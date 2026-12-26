# frozen_string_literal: true

require "rails_helper"

RSpec.describe "term_electives rake tasks" do
  it "queues the import" do
    expect { run_task("term_electives:import") }.to have_enqueued_job(TermElectives::ImportJob)
      .and output("Queued the import of the term elective lists.\n").to_stdout
  end
end
