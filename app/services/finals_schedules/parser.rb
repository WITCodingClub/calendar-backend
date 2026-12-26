# frozen_string_literal: true

module FinalsSchedules
  # Parses a finals PDF and saves one FinalExam per CRN for the term.
  class Parser < ApplicationService
    TRACKED_ATTRIBUTES = %w[exam_date start_time end_time location combined_crns].freeze

    attr_reader :pdf_content, :term

    def initialize(pdf_content:, term:)
      @pdf_content = pdf_content
      @term        = term
    end

    def call
      validate!

      parser  = TableParser.new
      entries = parser.parse(::PdfText.extract(pdf_content))
      results = process_exam_entries(entries)

      {
        total:         entries.count,
        created:       results[:created],
        updated:       results[:updated],
        unchanged:     results[:unchanged],
        linked:        results[:linked],
        orphan:        results[:orphan],
        rooms_created: results[:rooms_created],
        errors:        parser.warnings + results[:errors]
      }
    end

    private

    def validate!
      raise ArgumentError, "PDF content is required" if pdf_content.blank?
    end

    def process_exam_entries(entries)
      created = updated = unchanged = linked = orphan = rooms_created = 0
      errors = []

      entries.each do |entry|
        # A transaction for each entry: a database error rolls back only this
        # entry. requires_new makes it a savepoint inside an open transaction.
        ActiveRecord::Base.transaction(requires_new: true) do
          rooms_created += ExamRooms.create_missing_rooms!(entry[:location])

          final_exam = FinalExam.find_or_initialize_by(crn: entry[:crn], term: term)
          was_new    = final_exam.new_record?
          course     = Course.find_by(crn: entry[:crn], term: term)

          final_exam.assign_attributes(
            course:        course,
            exam_date:     entry[:date],
            start_time:    entry[:start_time],
            end_time:      entry[:end_time],
            location:      entry[:location],
            combined_crns: entry[:combined_crns]
          )
          diff = final_exam.changes.slice(*TRACKED_ATTRIBUTES)
          # A row whose exam fields the PDF does not change counts as unchanged,
          # not updated. A new course link alone shows in the linked count.
          changed = diff.any?

          if final_exam.save
            if was_new
              created += 1
            elsif changed
              updated += 1
            else
              unchanged += 1
            end
            course ? linked += 1 : orphan += 1
          else
            errors << "Failed to save final exam for CRN #{entry[:crn]}: #{final_exam.errors.full_messages.join(', ')}"
          end
        end
      rescue => e
        Rails.error.report(e, handled: true, context: { crn: entry[:crn] })
        errors << "Error processing CRN #{entry[:crn]}: #{e.message}"
      end

      { created: created, updated: updated, unchanged: unchanged, linked: linked, orphan: orphan,
        rooms_created: rooms_created, errors: errors }
    end
  end
end
