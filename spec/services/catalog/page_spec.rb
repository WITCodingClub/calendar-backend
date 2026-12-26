# frozen_string_literal: true

require "rails_helper"

RSpec.describe Catalog::Page do
  it "reads an empty per_page as the default" do
    expect(described_class.new(:sections, per_page: "").per_page).to eq(described_class.default_size(:sections))
  end

  it "uses the smaller MCP sizes for the mcp surface" do
    page = described_class.new(:sections, per_page: 500, surface: :mcp)

    expect(page.per_page).to eq(described_class.max_size(:sections, surface: :mcp))
    expect(described_class.new(:instructors, surface: :mcp).per_page).to eq(10)
  end
end
