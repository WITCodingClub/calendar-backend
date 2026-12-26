# frozen_string_literal: true

require "rails_helper"

RSpec.describe CatalogYearPolicy do
  let(:record) { build(:catalog_year) }

  it_behaves_like "an admin-only policy", %i[index? show? import? course_comparison?]
end
