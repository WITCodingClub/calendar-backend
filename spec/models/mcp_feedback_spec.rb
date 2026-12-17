# frozen_string_literal: true

require "rails_helper"

# == Schema Information
#
# Table name: mcp_feedbacks
#
#  id                   :bigint           not null, primary key
#  description          :text             not null
#  fingerprint          :string           not null
#  github_issue_number  :integer
#  github_issue_url     :string
#  intent               :text
#  kind                 :string           not null
#  tool_name            :string
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  oauth_application_id :bigint
#  user_id              :bigint
#
# Indexes
#
#  index_mcp_feedbacks_on_created_at            (created_at)
#  index_mcp_feedbacks_on_fingerprint           (fingerprint)
#  index_mcp_feedbacks_on_oauth_application_id  (oauth_application_id)
#  index_mcp_feedbacks_on_user_id               (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (oauth_application_id => oauth_applications.id) ON DELETE => nullify
#  fk_rails_...  (user_id => users.id) ON DELETE => cascade
#
RSpec.describe McpFeedback do
  include ActiveJob::TestHelper

  it { is_expected.to belong_to(:user).optional }
  it { is_expected.to belong_to(:oauth_application).class_name("Doorkeeper::Application").optional }
  it { is_expected.to validate_presence_of(:description) }
  it { is_expected.to validate_length_of(:description).is_at_most(described_class::DESCRIPTION_MAX_LENGTH) }

  it do
    expect(subject).to define_enum_for(:kind)
      .with_values(described_class::KINDS.index_by(&:itself))
      .backed_by_column_of_type(:string)
      .validating
  end

  it "queues the issue job after the save" do
    expect { create(:mcp_feedback) }.to have_enqueued_job(McpTools::FeedbackIssueJob)
  end

  # The fingerprint comes from three fields in a callback, so no matcher covers it.
  it "gives reports that differ only in case, spaces, and punctuation the same fingerprint" do
    one = create(:mcp_feedback, tool_name: "get_section", description: "Seats are null.")
    two = create(:mcp_feedback, tool_name: "get_section", description: "  seats ARE null ")
    other = create(:mcp_feedback, tool_name: "get_course", description: "Seats are null.")

    expect(two.fingerprint).to eq(one.fingerprint)
    expect(other.fingerprint).not_to eq(one.fingerprint)
  end

  it "tells apart reports in other scripts" do
    one = create(:mcp_feedback, description: "教室が違います")
    two = create(:mcp_feedback, description: "時間が違います")

    expect(two.fingerprint).not_to eq(one.fingerprint)
  end

  it "tells apart reports with no letters or digits" do
    expect(create(:mcp_feedback, description: "🔥🔥").fingerprint).not_to eq(create(:mcp_feedback, description: "🧊").fingerprint)
  end

  it "is deleted with its user" do
    feedback = create(:mcp_feedback)

    feedback.user.destroy!

    expect(described_class.exists?(feedback.id)).to be(false)
  end

  describe "#original" do
    it "finds the latest other report with the same fingerprint that has an issue" do
      create(:mcp_feedback, :with_issue, description: "Seats are null.")
      latest = create(:mcp_feedback, :with_issue, description: "Seats are null.")
      create(:mcp_feedback, description: "Seats are null.")
      repeat = create(:mcp_feedback, description: "seats are null")

      expect(repeat.original).to eq(latest)
    end

    it "is nil when no earlier report has an issue" do
      expect(create(:mcp_feedback).original).to be_nil
    end
  end

  describe ".limit_reached?" do
    let(:user) { create(:user) }

    it "is true after DAILY_LIMIT reports from the user in one day" do
      create_list(:mcp_feedback, described_class::DAILY_LIMIT - 1, user: user)
      create(:mcp_feedback, user: user, created_at: 2.days.ago)
      create(:mcp_feedback)

      expect(described_class.limit_reached?(user)).to be(false)

      create(:mcp_feedback, user: user)

      expect(described_class.limit_reached?(user)).to be(true)
    end
  end
end
