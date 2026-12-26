# frozen_string_literal: true

require "rails_helper"

RSpec.describe AcademicProfiles::HssMatcher do
  subject(:matcher) { described_class.new(AcademicProfiles::CourseKeys.new({ [ "PHIL", 4501 ] => [ [ "PHIL", 4500 ] ] })) }

  let(:course) { Struct.new(:subject_code, :course_number) { def key = [ subject_code, course_number ] } }
  let(:ethics) { { "name" => "Ethics", "subject_codes" => [], "courses" => %w[PHIL4501] } }
  let(:humanities) { { "name" => "Humanities", "subject_codes" => %w[PHIL HIST], "courses" => [] } }
  let(:open_category) { { "name" => "Writing intensive", "subject_codes" => [], "courses" => [] } }

  it "matches a course by subject, by course, and by a course code alias" do
    expect(matcher.in_category?(ethics, course.new("PHIL", 4501))).to be(true)
    expect(matcher.in_category?(ethics, course.new("PHIL", 4500))).to be(true)
    expect(matcher.in_category?(ethics, course.new("PHIL", 1000))).to be(false)
    expect(matcher.in_category?(humanities, course.new("HIST", 1000))).to be(true)
  end

  it "counts an English course as Humanities only when it is the third English course" do
    english = course.new("ENGL", 2200)

    expect(matcher.in_category?(humanities, english)).to be(false)
    expect(matcher.in_category?(humanities, english, english_humanities: english)).to be(true)
  end
end
