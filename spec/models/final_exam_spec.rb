# frozen_string_literal: true

require "rails_helper"

# == Schema Information
#
# Table name: final_exams
#
#  id            :bigint           not null, primary key
#  combined_crns :text
#  crn           :integer
#  end_time      :integer          not null
#  exam_date     :date             not null
#  location      :string
#  notes         :text
#  start_time    :integer          not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  course_id     :bigint
#  term_id       :bigint           not null
#
# Indexes
#
#  index_final_exams_on_course_id        (course_id)
#  index_final_exams_on_crn_and_term_id  (crn,term_id) UNIQUE
#  index_final_exams_on_term_id          (term_id)
#
# Foreign Keys
#
#  fk_rails_...  (course_id => courses.id)
#  fk_rails_...  (term_id => terms.id)
#
RSpec.describe FinalExam do
  describe "associations and validations" do
    subject { create(:final_exam) }

    it { is_expected.to belong_to(:term) }
    it { is_expected.to belong_to(:course).optional }
    it { is_expected.to have_many(:calendar_events).dependent(:nullify) }

    it { is_expected.to validate_presence_of(:crn) }
    it { is_expected.to validate_presence_of(:exam_date) }
    it { is_expected.to validate_presence_of(:start_time) }
    it { is_expected.to validate_presence_of(:end_time) }
    it do
      expect(subject).to validate_uniqueness_of(:crn)
        .scoped_to(:term_id)
        .with_message("can only have one final exam per CRN per term")
    end

    # #end_time_after_start_time is a custom cross-field validation, not a
    # one-liner (validate_numericality_of has no "relative to another
    # attribute" comparison).
  end

  describe "#combined_crns" do
    it "decodes a double-encoded JSON string from the backend import" do
      exam = described_class.new(crn: 11111, combined_crns: "[11111, 22222]")

      expect(exam.combined_crns).to eq([ 11111, 22222 ])
    end

    it "splits a plain string that is not JSON" do
      exam = described_class.new(crn: 11111, combined_crns: "11111, 22222")

      expect(exam.combined_crns).to eq(%w[11111 22222])
    end
  end

  describe "#combined_crns_display" do
    it "joins a double-encoded JSON string without an error" do
      exam = described_class.new(crn: 11111, combined_crns: "[11111, 22222]")

      expect(exam.combined_crns_display).to eq("11111, 22222")
    end

    it "falls back to the crn when combined_crns is nil" do
      exam = described_class.new(crn: 11111, combined_crns: nil)

      expect(exam.combined_crns_display).to eq("11111")
    end
  end

  describe "end time validation" do
    # Custom cross-field validation: no shoulda matcher compares two attributes.
    it "is invalid when the end is not after the start" do
      exam = build(:final_exam, start_time: 1000, end_time: 1000)

      expect(exam).not_to be_valid
      expect(exam.errors[:end_time]).to include("must be after start time")
    end
  end

  describe ".finals_week_start" do
    let(:term) { create(:term) }

    it "skips an early date that holds few of the term's exams" do
      create(:final_exam, term: term, exam_date: Date.new(2026, 11, 19))
      create_list(:final_exam, 5, term: term, exam_date: Date.new(2026, 12, 10))
      create_list(:final_exam, 5, term: term, exam_date: Date.new(2026, 12, 11))

      expect(described_class.finals_week_start(term.id)).to eq(Date.new(2026, 12, 10))
    end

    it "falls back to the earliest date when no date holds enough of the exams" do
      (1..11).each { |day| create(:final_exam, term: term, exam_date: Date.new(2026, 12, day)) }

      expect(described_class.finals_week_start(term.id)).to eq(Date.new(2026, 12, 1))
    end
  end

  describe ".finals_week_starts" do
    it "gives the start of finals week of each term and no key for a term with no exams" do
      fall, spring, empty = create_list(:term, 3)
      create(:final_exam, term: fall, exam_date: Date.new(2026, 11, 19))
      create_list(:final_exam, 10, term: fall, exam_date: Date.new(2026, 12, 10))
      create(:final_exam, term: spring, exam_date: Date.new(2027, 4, 26))

      expect(described_class.finals_week_starts([ fall.id, spring.id, empty.id ]))
        .to eq(fall.id => Date.new(2026, 12, 10), spring.id => Date.new(2027, 4, 26))
    end
  end

  describe "scopes" do
    include ActiveSupport::Testing::TimeHelpers

    let(:term) { create(:term) }

    it ".orphan and .linked split exams by course" do
      linked = create(:final_exam, term: term, course: create(:course, term: term))
      orphan = create(:final_exam, term: term)

      expect(described_class.linked).to contain_exactly(linked)
      expect(described_class.orphan).to contain_exactly(orphan)
    end
  end

  describe "linking the course on save" do
    let(:term) { create(:term) }

    it "links the course with the same crn and term" do
      course = create(:course, term: term, crn: 82_222)

      expect(create(:final_exam, term: term, crn: 82_222).course).to eq(course)
    end

    it "links a course that was created after the exam, on the next save" do
      exam = create(:final_exam, term: term, crn: 82_222)
      course = create(:course, term: term, crn: 82_222)

      exam.update!(location: "ZZQ 112")

      expect(exam.reload.course).to eq(course)
    end

    it "ignores a course with the same crn in another term" do
      create(:course, crn: 82_222)

      expect(create(:final_exam, term: term, crn: 82_222).course).to be_nil
    end
  end

  describe "linked? and orphan?" do
    it "reflect the course" do
      linked = build(:final_exam, course: build(:course))
      orphan = build(:final_exam)

      expect([ linked.linked?, linked.orphan? ]).to eq([ true, false ])
      expect([ orphan.linked?, orphan.orphan? ]).to eq([ false, true ])
    end
  end

  describe "time formatting" do
    let(:exam) { build(:final_exam, start_time: 805, end_time: 1530) }

    it "formats 24-hour times" do
      expect([ exam.formatted_start_time, exam.formatted_end_time ]).to eq([ "08:05", "15:30" ])
    end

    it "formats 12-hour times" do
      expect([ exam.formatted_start_time_ampm, exam.formatted_end_time_ampm ]).to eq([ "8:05 AM", "3:30 PM" ])
    end
  end

  describe "#duration_hours" do
    it "counts hours and minutes" do
      expect(build(:final_exam, start_time: 830, end_time: 1115).duration_hours).to eq(2.75)
      expect(build(:final_exam, start_time: 1505, end_time: 1705).duration_hours).to eq(2.0)
    end
  end

  describe "#time_of_day" do
    it "names the part of the day" do
      expect(build(:final_exam, start_time: 800).time_of_day).to eq("morning")
      expect(build(:final_exam, start_time: 1300).time_of_day).to eq("afternoon")
      expect(build(:final_exam, start_time: 1800).time_of_day).to eq("evening")
    end
  end

  describe "course details" do
    it "#course_code falls back to the crn" do
      expect(build(:final_exam, crn: 86_666).course_code).to eq("CRN 86666")
    end

    context "with instructors" do
      let(:course) { create(:course) }
      let(:exam) { create(:final_exam, term: course.term, course: course) }

      it "returns TBA without a course or instructors" do
        expect([ build(:final_exam).primary_instructor, build(:final_exam).all_instructors ]).to eq([ "TBA", "TBA" ])
        expect([ exam.primary_instructor, exam.all_instructors ]).to eq([ "TBA", "TBA" ])
      end

      it "names the instructors" do
        course.faculties << create(:faculty, first_name: "Ada", last_name: "Lovelace", display_name: nil)
        course.faculties << create(:faculty, first_name: "Alan", last_name: "Turing", display_name: nil)

        expect(exam.primary_instructor).to eq("Ada Lovelace")
        expect(exam.all_instructors).to eq("Ada Lovelace, Alan Turing")
      end
    end
  end
end
