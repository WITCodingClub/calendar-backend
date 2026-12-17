# frozen_string_literal: true

require "rails_helper"

RSpec.describe McpTools::RequestTool do
  let(:user) { create(:user) }

  it "saves a missing_tool report with the intent" do
    result = described_class.call(server_context: mcp_context(user), description: "A tool for parking permits.",
                                  intent: "The student asked how to get a parking permit.")

    expect(result.error?).to be(false)
    expect(result.structured_content).to eq(recorded: true, message: described_class::MESSAGE)
    expect(McpFeedback.sole).to have_attributes(
      kind: "missing_tool", tool_name: nil, description: "A tool for parking permits.",
      intent: "The student asked how to get a parking permit."
    )
  end

  it "refuses an empty description" do
    result = described_class.call(server_context: mcp_context(user), description: "")

    expect(result.error?).to be(true)
  end
end
