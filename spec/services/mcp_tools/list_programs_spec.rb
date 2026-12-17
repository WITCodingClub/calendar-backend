# frozen_string_literal: true

require "rails_helper"

RSpec.describe McpTools::ListPrograms do
  let(:user) { create(:user) }
  let!(:older) { create(:catalog_year, :imported, start_year: 2023) }
  let!(:newer) { create(:catalog_year, :imported, start_year: 2024) }

  def call(**arguments) = described_class.call(server_context: mcp_context(user), **arguments)

  def text(result) = result.content.first[:text]

  before do
    major = create(:degree_program, slug: "widget-design-bs", name: "Widget Design, B.S.")
    create(:requirement_set, degree_program: major, catalog_year: newer, name: "Widget Design, B.S.")
    create(:requirement_set, degree_program: major, catalog_year: older, name: "Widget Design Bachelor of Science")
    minor = create(:degree_program, :minor, slug: "gear-minor", name: "Gear Minor")
    create(:requirement_set, degree_program: minor, catalog_year: newer, name: "Gear Minor")
  end

  it "lists the programs of the newest catalog year, and the catalog years" do
    result = call

    expect(result.structured_content).to include(catalog_year: "2024-2025", catalog_years: %w[2024-2025 2023-2024])
    expect(result.structured_content[:programs].pluck(:slug)).to eq(%w[gear-minor widget-design-bs])
    expect(result.structured_content[:advisory][:message]).to include("academic advisor")
  end

  it "takes a catalog year, a kind, and words" do
    expect(call(catalog_year: "2023").structured_content[:programs].pluck(:name)).to eq([ "Widget Design Bachelor of Science" ])
    expect(call(kind: [ "minor" ]).structured_content[:programs].pluck(:slug)).to eq(%w[gear-minor])
    expect(call(q: "widget").structured_content[:programs].pluck(:slug)).to eq(%w[widget-design-bs])
  end

  it "takes the filters that Catalog::ProgramQuery declares, with a list for kind and level, as the REST API does" do
    properties = described_class.input_schema.to_h[:properties]

    expect(properties.keys).to contain_exactly(:catalog_year, :kind, :level, :q, :parent_program, :intent)
    expect(properties[:kind]).to include(type: "array", items: { type: "string", enum: DegreeProgram::KINDS.values })
    expect(call(kind: %w[minor bachelor]).structured_content[:programs].pluck(:slug)).to eq(%w[gear-minor widget-design-bs])
  end

  it "lists the concentrations of a major" do
    major = DegreeProgram.find_by!(slug: "widget-design-bs")
    concentration = create(:degree_program, :concentration, parent_program: major, slug: "widget-design-bs-gears")
    create(:requirement_set, degree_program: concentration, catalog_year: newer)

    expect(call(parent_program: "widget-design-bs").structured_content[:programs].pluck(:slug)).to eq(%w[widget-design-bs-gears])
    expect(text(call(parent_program: "gear"))).to include("parent_program must be the slug")
  end

  it "returns tool errors for a year that is not imported or a bad filter" do
    expect(text(call(catalog_year: "2015-2016"))).to include("No 2015-2016 catalog", "2024-2025, 2023-2024")
    expect(text(call(catalog_year: "2015-2016"))).not_to include("not imported yet")
    expect(text(call(catalog_year: "soon"))).to include("catalog_year must be a catalog year")
    expect(text(call(kind: [ "doctorate" ]))).to include("kind must be one of")
  end

  it "says when no catalog year is imported" do
    CatalogYear.update_all(status: "pending")

    expect(text(call)).to include("no degree program data yet")
  end
end
