# frozen_string_literal: true

require "rails_helper"

RSpec.describe Catalog::EnsureFutureTermsJob do
  include ActiveSupport::Testing::TimeHelpers

  def terms_created
    Term.all.map { |t| [ t.year, t.season ] }
  end

  context "in the fall" do
    around { |example| travel_to(Date.new(2026, 10, 9)) { example.run } }

    it "creates the current term and the next six, in order" do
      described_class.perform_now

      expect(terms_created).to match_array(
        [ [ 2026, "fall" ], [ 2027, "spring" ], [ 2027, "summer" ], [ 2027, "fall" ],
          [ 2028, "spring" ], [ 2028, "summer" ], [ 2028, "fall" ] ]
      )
    end

    it "honors terms_ahead" do
      described_class.perform_now(terms_ahead: 1)

      expect(terms_created).to match_array([ [ 2026, "fall" ], [ 2027, "spring" ] ])
    end

    it "keeps existing terms and does not duplicate them" do
      existing = create(:term, year: 2027, season: :spring, uid: 202720, catalog_imported: true)

      expect { described_class.perform_now }.to change(Term, :count).by(6)

      expect(Term.where(year: 2027, season: :spring).count).to eq(1)
      expect(existing.reload.catalog_imported).to be(true)
    end
  end
end
