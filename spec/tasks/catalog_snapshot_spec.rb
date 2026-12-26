# frozen_string_literal: true

require "rails_helper"

RSpec.describe "catalog:snapshot rake tasks" do
  it "exports the catalog to FILE and imports it back into empty tables" do
    course = create(:course, term: create(:term, uid: 202710, year: 2026, season: :fall))

    Dir.mktmpdir do |dir|
      path = File.join(dir, "catalog.json.gz")
      with_env("FILE" => path) do
        expect { run_task("catalog:snapshot:export") }.to output(/Wrote #{Regexp.escape(path)}: 1 terms.*1 courses/).to_stdout

        Catalog::Snapshot::TABLES.values.reverse_each { |model, _columns| model.constantize.delete_all }

        expect { run_task("catalog:snapshot:import") }.to output(/Imported #{Regexp.escape(path)}/).to_stdout
      end
      expect(Course.find(course.id).crn).to eq(course.crn)
    end
  end
end
