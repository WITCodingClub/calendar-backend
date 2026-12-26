# frozen_string_literal: true

require "rails_helper"

# == Schema Information
#
# Table name: passkey_handoffs
#
#  id          :bigint           not null, primary key
#  code_digest :string           not null
#  expires_at  :datetime         not null
#  purpose     :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  passkey_id  :bigint
#  user_id     :bigint           not null
#
# Indexes
#
#  index_passkey_handoffs_on_code_digest  (code_digest) UNIQUE
#  index_passkey_handoffs_on_expires_at   (expires_at)
#  index_passkey_handoffs_on_passkey_id   (passkey_id)
#  index_passkey_handoffs_on_user_id      (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (passkey_id => passkeys.id) ON DELETE => cascade
#  fk_rails_...  (user_id => users.id)
#
RSpec.describe PasskeyHandoff, type: :model do
  subject { create(:passkey_handoff) }

  it { is_expected.to belong_to(:user) }
  it { is_expected.to belong_to(:passkey).optional }

  it { is_expected.to validate_presence_of(:code_digest) }
  it { is_expected.to validate_uniqueness_of(:code_digest) }
  it { is_expected.to validate_presence_of(:purpose) }
  it { is_expected.to validate_inclusion_of(:purpose).in_array(%w[register session]) }
  it { is_expected.to validate_presence_of(:expires_at) }

  # The rule holds for one purpose only, so validate_presence_of does not cover it.
  it "needs a passkey for a session handoff" do
    expect(build(:passkey_handoff, purpose: "session", passkey: nil)).not_to be_valid
    expect(build(:passkey_handoff, purpose: "session", passkey: create(:passkey))).to be_valid
  end

  it "gives the code to one of two requests that read the row at the same time" do
    code = described_class.issue!(user: create(:user), purpose: "register")
    row  = described_class.find_by!(purpose: "register")
    # The other request deletes the row after this one read it.
    allow(described_class).to receive(:find_by).and_wrap_original do |original, *args, **kwargs|
      original.call(*args, **kwargs).tap { described_class.where(id: row.id).delete_all }
    end

    expect(described_class.consume(code: code, purpose: "register")).to be_nil
  end
end
