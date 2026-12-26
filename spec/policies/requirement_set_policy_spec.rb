# frozen_string_literal: true

require "rails_helper"

RSpec.describe RequirementSetPolicy do
  let(:record) { build(:requirement_set) }

  it_behaves_like "an admin-only policy", %i[index? show? review?]
end
