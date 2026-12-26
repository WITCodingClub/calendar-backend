# frozen_string_literal: true

require "rails_helper"

RSpec.describe CourseCodeAliasPolicy do
  let(:record) { build(:course_code_alias) }

  it_behaves_like "an admin-only policy", %i[index? review? destroy?]
end
