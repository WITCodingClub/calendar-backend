# frozen_string_literal: true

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
FactoryBot.define do
  factory :display_token do
    association :user
    name { "Desk display" }

    trait :revoked do
      revoked_at { Time.current }
    end
  end
end
