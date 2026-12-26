# frozen_string_literal: true

module FinalsSchedules
  # Finds the final exams of one term, in date and time order. The dashboard
  # finals page and the admin finals schedule pages use this object.
  #
  # q: a course code ("COMP 2350") matches that course, a five-digit number
  # matches a CRN, and other words match the course title or subject, each
  # word on its own.
  class FinalExamQuery
    # @return [ActiveRecord::Relation<FinalExam>]
    def call(term:, q: nil, course_ids: nil)
      relation = FinalExam.where(term: term).includes(course: :faculties).order(:exam_date, :start_time, :crn)
      relation = relation.where(course_id: course_ids) unless course_ids.nil?
      q.present? ? search(relation, q.to_s.strip) : relation
    end

    private

    def search(relation, query)
      relation = relation.left_joins(:course)
      subject_code, course_number = CourseCode.parse(query)
      if subject_code
        return relation.where(courses: { course_number: course_number })
                       .where(*CourseCode.subject_condition("courses.subject", [ subject_code ]))
      end

      query.split.reduce(relation) do |scope, word|
        next scope.where(crn: word.to_i) if word.match?(/\A\d{5}\z/)

        WordSearch.call(scope, word, "courses.title", "courses.subject")
      end
    end
  end
end
