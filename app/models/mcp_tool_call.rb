# frozen_string_literal: true

# One MCP tool call (docs/mcp.md, "Agent feedback"). McpTools::Server records
# it after the call: the tool, the result, the time it took, and the intent
# that the AI client gave in the intent argument, and a digest of the other
# arguments (never their values). The rows show why agents
# call each tool and where calls fail. They are kept for RETENTION, then
# Cleanup::ExpiredRecordsJob deletes them.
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
class McpToolCall < ApplicationRecord
  include Expirable

  RETENTION = 90.days
  INTENT_MAX_LENGTH = 500
  STATUSES = %w[ok error input_required declined cancelled].freeze

  belongs_to :user
  belongs_to :oauth_application, class_name: "Doorkeeper::Application", optional: true

  validates :tool_name, presence: true
  validates :status, inclusion: { in: STATUSES }

  before_validation { self.expires_at ||= RETENTION.from_now }

  # A digest of the arguments without the intent: equal arguments give an
  # equal digest, so repeated calls show, but no value is stored.
  def self.arguments_digest(arguments)
    return nil unless arguments.is_a?(Hash)

    rest = canonical(arguments.to_h.transform_keys(&:to_s).except("intent"))
    OpenSSL::HMAC.hexdigest("SHA256", digest_key, JSON.generate(rest))[0, 16]
  end

  # Hashes at every depth sorted by key, so the order of keys does not count.
  def self.canonical(value)
    case value
    when Hash  then value.to_h { |key, item| [ key.to_s, canonical(item) ] }.sort.to_h
    when Array then value.map { |item| canonical(item) }
    else value
    end
  end

  # A keyed digest: without the key, a guess of a small value, such as a
  # friend id or a CRN, cannot be checked against the stored digest.
  DIGEST_SALT = "mcp tool call arguments v1"

  def self.digest_key
    @digest_key ||= Rails.application.key_generator.generate_key(DIGEST_SALT, 32)
  end

  # An intent is free text from the AI client, so it is cut, not refused.
  def intent=(value)
    super(value.is_a?(String) ? value.squish.truncate(INTENT_MAX_LENGTH).presence : nil)
  end
end
