# frozen_string_literal: true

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
FactoryBot.define do
  factory :mcp_tool_call do
    association :user
    tool_name { "list_terms" }
    status { "ok" }
    duration_ms { 12 }

    trait :with_intent do
      intent { "The student asked which terms have classes." }
    end
  end
end
