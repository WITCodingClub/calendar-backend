# frozen_string_literal: true

module AcademicProfiles
  # The one test for a co-op semester row of a plan of study. Every service
  # that reads the rows of DegreeProgress uses it.
  #
  # A co-op semester is COOP 3500 or COOP 4500 (required) or COOP 5000
  # (additional). COOP 2500 is a normal course row. COOP 3000 (COOP 300
  # before 2015-16) is an optional co-op: a work term the student can skip
  # (#1070).
  module CoOpRows
    # The codes of a co-op semester, as "COOP 3500".
    CODES = SharedElectiveList::CO_OP_TERMS.map { |key| CourseCode.format(*key) }.freeze
    # The codes of the optional co-op ("Pre-Cooperative Work Term").
    OPTIONAL_CODES = [ "COOP 3000", "COOP 300" ].freeze

    module_function

    # A row of the Co-op elective list, or a co-op course row (COOP 3500),
    # or a choice of co-op courses. Most plans list a co-op semester as a
    # course row with no elective list.
    def co_op?(row)
      return true if SharedElectiveList.kind_of(row[:elective_list]) == :co_op

      codes = [ row[:code], *row[:options] ].compact
      codes.any? && codes.all? { |code| CODES.include?(code) }
    end

    # A course row of the optional co-op. It is not a co-op semester of
    # co_op?, so it does not count in summary.co_ops.
    def optional?(row) = row[:kind] == "course" && OPTIONAL_CODES.include?(row[:code])

    # A work term row: a co-op semester or the optional co-op. A plan
    # semester or a term with only these rows is a co-op term.
    def work_term?(row) = co_op?(row) || optional?(row)
  end
end
