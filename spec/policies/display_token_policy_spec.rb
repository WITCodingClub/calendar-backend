# frozen_string_literal: true

require "rails_helper"

RSpec.describe DisplayTokenPolicy do
  it_behaves_like "an owner-revocable policy", DisplayToken, :display_token
end
