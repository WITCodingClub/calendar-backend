# frozen_string_literal: true

namespace :terms do
  desc "Update term dates from valid course data"
  task update_from_courses: :environment do
    puts "Updating term dates from valid course data..."

    Term.find_each do |term|
      old_start = term.start_date
      old_end   = term.end_date

      term.update_dates_from_courses!
      term.reload

      if term.start_date != old_start || term.end_date != old_end
        puts "  #{term.name}: #{old_start} to #{old_end} -> #{term.start_date} to #{term.end_date}"
      end
    end

    puts "Done!"
  end
end
