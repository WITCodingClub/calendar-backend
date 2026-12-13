# frozen_string_literal: true

require "rails_helper"

# == Schema Information
#
# Table name: display_tokens
#
#  id           :bigint           not null, primary key
#  last4        :string           not null
#  last_used_at :datetime
#  name         :string           not null
#  revoked_at   :datetime
#  token_digest :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  user_id      :bigint           not null
#
# Indexes
#
#  index_display_tokens_on_token_digest  (token_digest) UNIQUE
#  index_display_tokens_on_user_id       (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id) ON DELETE => cascade
#
RSpec.describe DisplayToken do
  include ActiveSupport::Testing::TimeHelpers

  describe "associations and validations" do
    subject { create(:display_token) }

    it { is_expected.to belong_to(:user) }
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_length_of(:name).is_at_most(DisplayToken::NAME_MAX_LENGTH) }
    it { is_expected.to validate_uniqueness_of(:token_digest) }
  end

  describe "the token" do
    it "keeps the raw token only on the new instance and stores its SHA-256 digest" do
      display_token = create(:display_token)

      expect(display_token.token).to start_with("witd_")
      expect(display_token.token_digest).to eq(OpenSSL::Digest::SHA256.hexdigest(display_token.token))
      expect(display_token.last4).to eq(display_token.token.last(4))
      expect(described_class.find(display_token.id).token).to be_nil
    end
  end

  describe ".from_header" do
    it "reads the token after the Bearer scheme, in any case and without outer spaces" do
      expect([ "Bearer witd_sample", "bearer witd_sample", " Bearer witd_sample " ]
        .map { |header| described_class.from_header(header) }).to all(eq("witd_sample"))
    end

    it "gives nil for a missing header, an empty token, or the word Bearer alone" do
      expect([ nil, "", "Bearer ", "Bearer", "bearer" ].map { |header| described_class.from_header(header) })
        .to all(be_nil)
    end
  end

  describe ".authenticate" do
    let!(:display_token) { create(:display_token) }

    it "finds an active token by its raw value" do
      expect(described_class.authenticate(display_token.token)).to eq(display_token)
    end

    it "finds nothing for a blank, a wrong, or a revoked token" do
      expect(described_class.authenticate("")).to be_nil
      expect(described_class.authenticate("witd_wrong")).to be_nil

      raw = display_token.token
      display_token.revoke!
      expect(described_class.authenticate(raw)).to be_nil
    end
  end

  describe "#touch_last_used!" do
    it "writes the time at most once in each interval" do
      display_token = create(:display_token)
      start = Time.zone.local(2026, 12, 14, 9)

      travel_to(start) { display_token.touch_last_used! }
      travel_to(start + 2.minutes) { display_token.touch_last_used! }
      expect(display_token.reload.last_used_at).to eq(start)

      travel_to(start + DisplayToken::LAST_USED_INTERVAL + 1.second) { display_token.touch_last_used! }
      expect(display_token.reload.last_used_at).to eq(start + DisplayToken::LAST_USED_INTERVAL + 1.second)
    end
  end

  describe "the active token limit" do
    it "refuses a new token when the user has the maximum number of active tokens" do
      user = create(:user)
      create_list(:display_token, DisplayToken::MAX_ACTIVE, user: user)

      extra = build(:display_token, user: user)
      expect(extra).not_to be_valid
      expect(extra.errors[:base].join).to include("#{DisplayToken::MAX_ACTIVE} active display tokens")
    end

    it "does not count revoked tokens" do
      user = create(:user)
      create_list(:display_token, DisplayToken::MAX_ACTIVE, :revoked, user: user)

      expect(build(:display_token, user: user)).to be_valid
    end
  end
end
