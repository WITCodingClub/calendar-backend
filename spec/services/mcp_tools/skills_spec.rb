# frozen_string_literal: true

require "rails_helper"

RSpec.describe McpTools::Skills do
  let(:skills) { described_class.all }

  def text_of(skill) = described_class::DIRECTORY.join(skill.name, "SKILL.md").read.squish

  it "loads one skill for each directory" do
    directories = described_class::DIRECTORY.children.select(&:directory?).map { |path| path.basename.to_s }

    expect(skills.map(&:name)).to match_array(directories)
  end

  it "has a skill for each prompt, so a client without prompts gets the same playbooks" do
    expect(skills.map(&:name)).to include(*McpTools::Prompts.all.map(&:name_value).map { |name| name.tr("_", "-") })
  end

  # Code spans in a SKILL.md are tool names only, so a renamed tool fails here.
  it "names only tools that the server has" do
    skills.each do |skill|
      names = text_of(skill).scan(/`([^`]+)`/).flatten.uniq

      expect(names - McpTools.names).to be_empty, "#{skill.name}: #{names - McpTools.names}"
    end
  end

  # The skills copy the registration rules as text. McpTools::Policy is the
  # source, so a change there must reach the skills too (docs/mcp.md).
  it "gives the override office and the plan confirmers from McpTools::Policy" do
    skills.each do |skill|
      expect(text_of(skill)).to include(McpTools::Policy::OVERRIDE_OFFICE, McpTools::Policy::PLAN_CONFIRMERS), skill.name
    end
  end

  it "gives the registration rules from McpTools::Policy in plan-term-schedule" do
    text = text_of(skills.find { |skill| skill.name == "plan-term-schedule" })

    expect(text).to include(McpTools::Policy::TIME_TICKET, McpTools::Policy::RAC,
                            McpTools::Policy::RAC_STUDENTS.upcase_first, McpTools::Policy::RAC_GIVER)
  end

  # Claude loads a scanned skill only under these limits (docs/mcp.md, "Skills").
  it "keeps each file under 100 KB and each skill under 400 KB" do
    skills.each do |skill|
      expect(skill.resources.map(&:size).max).to be < 100.kilobytes
      expect(skill.total_size).to be < 400.kilobytes
    end
  end
end
