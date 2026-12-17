# frozen_string_literal: true

require "rails_helper"

# == Schema Information
#
# Table name: mcp_tool_calls
#
#  id                   :bigint           not null, primary key
#  arguments_digest     :string
#  duration_ms          :integer
#  expires_at           :datetime         not null
#  intent               :text
#  status               :string           not null
#  tool_name            :string           not null
#  created_at           :datetime         not null
#  oauth_application_id :bigint
#  user_id              :bigint           not null
#
# Indexes
#
#  index_mcp_tool_calls_on_expires_at                (expires_at)
#  index_mcp_tool_calls_on_oauth_application_id      (oauth_application_id)
#  index_mcp_tool_calls_on_tool_name_and_created_at  (tool_name,created_at)
#  index_mcp_tool_calls_on_user_id                   (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (oauth_application_id => oauth_applications.id) ON DELETE => nullify
#  fk_rails_...  (user_id => users.id) ON DELETE => cascade
#
RSpec.describe McpToolCall do
  it { is_expected.to belong_to(:user) }
  it { is_expected.to belong_to(:oauth_application).class_name("Doorkeeper::Application").optional }
  it { is_expected.to validate_presence_of(:tool_name) }
  it { is_expected.to validate_inclusion_of(:status).in_array(described_class::STATUSES) }

  it "expires after the retention time" do
    call = create(:mcp_tool_call)

    expect(call.expires_at).to be_within(1.minute).of(described_class::RETENTION.from_now)
  end

  # The setter cleans free text from the client, so no matcher covers it.
  it "squishes and cuts the intent, and stores a blank or non-string intent as nil" do
    expect(build(:mcp_tool_call, intent: "  Find   the lab  ").intent).to eq("Find the lab")
    expect(build(:mcp_tool_call, intent: "a" * 600).intent.length).to eq(described_class::INTENT_MAX_LENGTH)
    expect(build(:mcp_tool_call, intent: "   ").intent).to be_nil
    expect(build(:mcp_tool_call, intent: { "x" => 1 }).intent).to be_nil
  end

  describe ".arguments_digest" do
    it "gives the same digest for the same arguments in any order, without the intent" do
      digest = described_class.arguments_digest({ crn: 123, term_uid: 202_610 })

      expect(described_class.arguments_digest({ "term_uid" => 202_610, "crn" => 123, "intent" => "x" })).to eq(digest)
      expect(described_class.arguments_digest({ crn: 124, term_uid: 202_610 })).not_to eq(digest)
      expect(described_class.arguments_digest({ filters: { a: 1, b: [ { d: 1, c: 2 } ] } }))
        .to eq(described_class.arguments_digest({ "filters" => { "b" => [ { "c" => 2, "d" => 1 } ], "a" => 1 } }))
    end

    it "gives nil for arguments that are not a Hash" do
      expect(described_class.arguments_digest(nil)).to be_nil
    end
  end
end
