# frozen_string_literal: true

# Development data.
#
# The catalog comes from a production export in db/seeds/catalog.json.gz. Make a
# new one with `bin/rails catalog:snapshot:export` (see Catalog::Snapshot). The
# export holds no student records, so seeds build fake people with factories.

if Course.exists?
  puts "The catalog already has courses. Skipping the catalog snapshot."
else
  puts "Importing the catalog snapshot..."
  Catalog::Snapshot.import(Catalog::Snapshot.read(Catalog::Snapshot::SEED_PATH))
  puts "  #{Term.count} terms, #{Course.count} courses, #{Faculty.count} faculty"
end

if Rails.env.development? && User.none?
  require_relative "seeds/people"

  people = Seeds::People.call
  puts "Created #{people.size} people. Sign in as #{Seeds::People::ADMIN_EMAIL} with password123." if people.any?
end
