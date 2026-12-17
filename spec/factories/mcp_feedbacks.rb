# frozen_string_literal: true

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
FactoryBot.define do
  factory :mcp_feedback do
    association :user
    kind { "bug" }
    description { Faker::Lorem.sentence(word_count: 12) }

    trait :with_issue do
      sequence(:github_issue_number) { |n| n }
      github_issue_url { "https://github.com/example/feedback/issues/#{github_issue_number}" }
    end
  end
end
