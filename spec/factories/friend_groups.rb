# frozen_string_literal: true

# == Schema Information
#
# Table name: friend_groups
#
#  id         :bigint           not null, primary key
#  color      :string
#  expires_at :datetime
#  name       :string           not null
#  shared     :boolean          default(FALSE), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :bigint           not null
#
# Indexes
#
#  index_friend_groups_on_expires_at              (expires_at) WHERE (expires_at IS NOT NULL)
#  index_friend_groups_on_user_id_and_lower_name  (user_id, lower((name)::text)) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id) ON DELETE => cascade
#
FactoryBot.define do
  factory :friend_group do
    user
    sequence(:name) { |n| "#{Faker::Lorem.word.capitalize} group #{n}" }

    trait :temporary do
      expires_at { 1.week.from_now }
    end

    # A group that its members see too.
    trait :shared do
      shared { true }
    end

    # A group that already holds accepted friends of its owner.
    trait :with_members do
      after(:create) do |group|
        create_list(:friend_group_membership, 2, friend_group: group)
      end
    end
  end
end
