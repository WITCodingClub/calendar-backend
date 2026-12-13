# frozen_string_literal: true

# A read-only token for an e-paper display, such as a TRMNL device
# (docs/display-feed.md). It opens GET /display/today for its owner and
# nothing else: it is not a JWT and has no UserSession, so the API refuses it.
#
# Only the SHA-256 digest is stored. The raw token is on the instance that
# made it, and the dashboard shows it once.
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
class DisplayToken < ApplicationRecord
  include EncodedIds::HashidIdentifiable

  set_public_id_prefix :dtk, min_hash_length: 12

  PREFIX             = "witd_"
  NAME_MAX_LENGTH    = 60
  MAX_ACTIVE         = 5
  # A display polls every few minutes. One write in this interval is enough
  # to show when the token was last used.
  LAST_USED_INTERVAL = 5.minutes

  belongs_to :user

  # The raw token, only on the instance that made it. It is never stored.
  attr_reader :token

  validates :name, presence: true, length: { maximum: NAME_MAX_LENGTH }
  validates :token_digest, presence: true, uniqueness: true
  validates :last4, presence: true
  validate :active_token_limit, on: :create

  before_validation :generate_token, on: :create

  scope :active, -> { where(revoked_at: nil) }
  scope :newest_first, -> { order(created_at: :desc) }

  def self.digest(token)
    OpenSSL::Digest::SHA256.hexdigest(token.to_s)
  end

  # The token in an Authorization header, or nil. TRMNL sends
  # "Bearer {{ token }}". With an empty field, the header can be "Bearer " or,
  # with the space trimmed, the word alone. Both mean no token. The scheme is
  # case-insensitive (RFC 7235). The feed controller and the Rack::Attack
  # throttle both use this method, so they agree on which requests have a token.
  def self.from_header(authorization)
    token = authorization.to_s.strip.sub(/\Abearer(\s+|\z)/i, "")
    token.presence
  end

  # The active token for a raw value, or nil.
  def self.authenticate(token)
    return nil if token.blank?

    active.find_by(token_digest: digest(token))
  end

  def revoked? = revoked_at.present?

  def revoke!
    update!(revoked_at: Time.current) unless revoked?
  end

  def touch_last_used!
    now = Time.current
    return if last_used_at && last_used_at > now - LAST_USED_INTERVAL

    update_column(:last_used_at, now)
  end

  private

  def generate_token
    return if token_digest.present?

    @token = "#{PREFIX}#{SecureRandom.urlsafe_base64(32)}"
    self.token_digest = self.class.digest(@token)
    self.last4 = @token.last(4)
  end

  def active_token_limit
    return unless user
    return if user.display_tokens.active.where.not(id: id).count < MAX_ACTIVE

    errors.add(:base, "You can have at most #{MAX_ACTIVE} active display tokens. Revoke one first.")
  end
end
