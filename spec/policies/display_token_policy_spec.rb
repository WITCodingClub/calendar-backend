# frozen_string_literal: true

require "rails_helper"

RSpec.describe DisplayTokenPolicy do
  let(:owner)         { create(:user) }
  let(:stranger)      { create(:user) }
  let(:display_token) { create(:display_token, user: owner) }

  it "lets any signed-in person list and make tokens" do
    expect(described_class.new(stranger, DisplayToken)).to have_attributes(index?: true, create?: true)
    expect(described_class.new(nil, DisplayToken)).to have_attributes(index?: false, create?: false)
  end

  it "lets only the owner revoke a token" do
    expect(described_class.new(owner, display_token).destroy?).to be(true)
    expect(described_class.new(stranger, display_token).destroy?).to be(false)
    expect(described_class.new(nil, display_token).destroy?).to be(false)
  end

  describe DisplayTokenPolicy::Scope do
    it "returns only the person's own tokens" do
      other_token = create(:display_token, user: stranger)

      expect(described_class.new(owner, DisplayToken).resolve).to contain_exactly(display_token)
      expect(described_class.new(stranger, DisplayToken).resolve).to contain_exactly(other_token)
      expect(described_class.new(nil, DisplayToken).resolve).to be_empty
    end
  end
end
