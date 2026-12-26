# frozen_string_literal: true

require "rails_helper"

RSpec.describe "catalog:backfill_course_details" do
  include ActiveJob::TestHelper

  it "seeds every course and enqueues a sync for each term with courses, newest first" do
    older = create(:term, uid: 202620, year: 2026, season: :spring)
    newer = create(:term, uid: 202720, year: 2027, season: :spring)
    create(:term, uid: 202730, year: 2027, season: :summer)
    create(:course, term: older)
    create(:course, term: newer)

    expect { run_task("catalog:backfill_course_details") }.to output(/Seeded 2 courses.*202720, 202620/m).to_stdout

    expect(CatalogCourse.count).to eq(2)
    expect(enqueued_jobs.select { |job| job["job_class"] == "Catalog::CourseDetailsSyncJob" }.map { |job| job["arguments"] })
      .to eq([ [ 202720 ], [ 202620 ] ])
  end

  describe "REFETCH" do
    around { |example| with_env("REFETCH" => nil) { example.run } }

    let(:term) { create(:term) }
    let!(:catalog_course) { create(:catalog_course, details_fetched_at: 1.day.ago) }

    before { create(:course, term: term) }

    it "queues a details sync for each term and keeps fresh courses fresh" do
      fetched_at = catalog_course.reload.details_fetched_at

      expect { run_task("catalog:backfill_course_details") }.to output(/Enqueued Catalog::CourseDetailsSyncJob for 1 terms/).to_stdout
      expect(Catalog::CourseDetailsSyncJob).to have_been_enqueued.with(term.uid)
      expect(catalog_course.reload.details_fetched_at).to eq(fetched_at)
    end

    it "marks every course to fetch again with REFETCH" do
      ENV["REFETCH"] = "1"

      expect { run_task("catalog:backfill_course_details") }.to output(/Marked 1 courses to fetch again/).to_stdout
      expect(catalog_course.reload.details_fetched_at).to be_nil
    end
  end
end
