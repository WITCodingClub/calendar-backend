# frozen_string_literal: true

# == Schema Information
#
# Table name: buildings
#
#  id                          :bigint           not null, primary key
#  abbreviation                :string           not null
#  formal_name                 :string
#  name                        :string           not null
#  twenty_five_live_checked_at :datetime
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  twenty_five_live_id         :integer
#
# Indexes
#
#  index_buildings_on_abbreviation         (abbreviation) UNIQUE
#  index_buildings_on_name                 (name) UNIQUE
#  index_buildings_on_twenty_five_live_id  (twenty_five_live_id) UNIQUE
#
require "rails_helper"

RSpec.describe Building, type: :model do
  fixtures :buildings

  it { is_expected.to have_many(:rooms).dependent(:restrict_with_exception) }

  describe "#tbd?" do
    it "is true for the ingest placeholder, a name with TBD in it, and a blank name" do
      expect(build(:building, abbreviation: "TBD", name: "To Be Determined")).to be_tbd
      expect(build(:building, name: "TBD Hall")).to be_tbd
      expect(build(:building, name: "")).to be_tbd
    end

    it "is false for a real building" do
      expect(build(:building, name: "FCT Sample Hall")).not_to be_tbd
    end
  end

  describe "#twenty_five_live_status" do
    let(:building) { buildings(:WT) }

    it "is :match when the name equals the 25Live formal name" do
      building.formal_name = "Wentworth Hall"

      expect(building.twenty_five_live_status).to eq(:match)
    end

    it "is :mismatch when the name differs from the 25Live formal name" do
      building.formal_name = "Wentworth"

      expect(building.twenty_five_live_status(sync_in_progress: true)).to eq(:mismatch)
    end

    it "is :stale when the last check is older than a missed weekly sync" do
      building.twenty_five_live_checked_at = 9.days.ago

      expect(building.twenty_five_live_status).to eq(:stale)
    end
  end
end
