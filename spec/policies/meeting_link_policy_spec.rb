# frozen_string_literal: true

require "rails_helper"

RSpec.describe MeetingLinkPolicy do
  it_behaves_like "an owner-revocable policy", MeetingLink, :meeting_link
end
