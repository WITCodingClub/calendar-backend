# frozen_string_literal: true

require "rails_helper"

RSpec.describe DegreeProgramPolicy do
  let(:record) { build(:degree_program) }

  it_behaves_like "an admin-only policy", %i[index? show?]
end
