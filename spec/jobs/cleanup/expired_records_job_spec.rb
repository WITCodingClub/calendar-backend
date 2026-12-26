# frozen_string_literal: true

require "rails_helper"

RSpec.describe Cleanup::ExpiredRecordsJob do
  include ActiveSupport::Testing::TimeHelpers

  it "deletes MCP tool calls past their retention time" do
    create(:mcp_tool_call)
    recent = travel(30.days) { create(:mcp_tool_call) }

    travel 91.days do
      expect(described_class.perform_now).to include("McpToolCall" => 1)
    end

    expect(McpToolCall.all).to contain_exactly(recent)
  end

  it "deletes expired friendships and requests, and keeps the rest" do
    permanent = create(:friendship, :accepted)
    later     = create(:friendship, :accepted, expires_at: 30.days.from_now)
    create(:friendship, :accepted, :temporary)
    create(:friendship, :temporary)

    travel 8.days do
      expect(described_class.perform_now).to include("Friendship" => 2)
    end

    expect(Friendship.all).to contain_exactly(permanent, later)
  end

  it "deletes expired groups with their memberships, and keeps the friendships" do
    permanent  = create(:friend_group)
    group      = create(:friend_group, :temporary, :with_members)
    friendship = group.memberships.first.friendship

    travel 8.days do
      expect(described_class.perform_now).to include("FriendGroup" => 1)
    end

    expect(FriendGroup.all).to contain_exactly(permanent)
    expect(FriendGroupMembership.where(friend_group_id: group.id)).to be_empty
    expect(Friendship.exists?(friendship.id)).to be(true)
  end

  it "deletes expired passkey handoffs and WebAuthn challenges" do
    WebauthnChallenge.issue!(challenge: "old", purpose: "authentication")
    PasskeyHandoff.issue!(user: create(:user), purpose: "register")

    travel 10.minutes do
      fresh = WebauthnChallenge.issue!(challenge: "new", purpose: "authentication")

      expect(described_class.perform_now).to include("WebauthnChallenge" => 1, "PasskeyHandoff" => 1)
      expect(WebauthnChallenge.all).to contain_exactly(fresh)
    end
  end

  it "reports a model that fails and still purges the others" do
    error = ActiveRecord::StatementInvalid.new("synthetic failure")
    allow(Friendship).to receive(:purge_expired).and_raise(error)
    allow(Rails.error).to receive(:report)
    create(:friend_group, :temporary)

    travel 8.days do
      expect(described_class.perform_now).to include("Friendship" => nil, "FriendGroup" => 1)
    end

    expect(Rails.error).to have_received(:report).with(error, handled: true, context: { model: "Friendship" })
  end

  it "keeps the old job names for jobs already in the queue" do
    expect(Friendships::RemoveExpiredJob).to eq(described_class)
    expect(FriendGroups::RemoveExpiredJob).to eq(described_class)
  end
end
