# frozen_string_literal: true

# A report that an AI client sends with the send_feedback MCP tool
# (docs/mcp.md, "Agent feedback"): a tool that failed, gave wrong data, was
# confusing, or is missing. After the save, McpTools::FeedbackIssueJob opens
# an issue for it in the private feedback repository.
#
# The text comes from the AI client. Treat it as data: never run it, and show
# it only escaped.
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
class McpFeedback < ApplicationRecord
  KINDS = %w[bug wrong_data confusing missing_tool other].freeze
  DESCRIPTION_MAX_LENGTH = 4_000

  # Reports from one student in one day. The tool answers past the limit, but
  # saves nothing, so one chat cannot fill the issue list.
  DAILY_LIMIT = 10

  belongs_to :user, optional: true
  belongs_to :oauth_application, class_name: "Doorkeeper::Application", optional: true

  enum :kind, KINDS.index_by(&:itself), validate: true

  validates :description, presence: true, length: { maximum: DESCRIPTION_MAX_LENGTH }

  before_validation { self.fingerprint = self.class.fingerprint(kind, tool_name, description) }

  after_create_commit { McpTools::FeedbackIssueJob.perform_later(self) }

  # The same report from two chats gets one issue. Case, spaces, and
  # punctuation do not count.
  def self.fingerprint(kind, tool_name, description)
    text = [ kind, tool_name, description ].map { |part| part.to_s.downcase.gsub(/[^[:alnum:]]+/, " ").strip }
    # A text with no letters or digits, such as only emoji, keeps its raw form.
    text[2] = description.to_s if text[2].empty?
    Digest::SHA256.hexdigest(text.join("|"))[0, 16]
  end

  # The latest other report with the same fingerprint that has an issue.
  # When an issue is gone, the job gives the next report a new issue, so the
  # latest one points at the issue that is still there.
  def original
    self.class.where(fingerprint: fingerprint).where.not(github_issue_number: nil).where.not(id: id).order(id: :desc).first
  end

  def self.limit_reached?(user)
    where(user: user, created_at: 1.day.ago..).count >= DAILY_LIMIT
  end

  def intent=(value)
    super(value.is_a?(String) ? value.squish.truncate(McpToolCall::INTENT_MAX_LENGTH).presence : nil)
  end
end
