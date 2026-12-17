# frozen_string_literal: true

require "rails_helper"

RSpec.describe McpTools::SendFeedback do
  include ActiveJob::TestHelper

  let(:user) { create(:user) }
  let(:application) { create(:oauth_application) }

  def call(**arguments)
    described_class.call(server_context: mcp_context(user, application: application), **arguments)
  end

  it "saves the report with the tool, the client, and the intent, and queues the issue" do
    result = nil
    expect do
      result = call(kind: "wrong_data", description: "Room is TBA but Banner lists WENTW 210.",
                    tool: "get_section", intent: "The student asked where COMP 2000 meets.")
    end.to have_enqueued_job(McpTools::FeedbackIssueJob)

    expect(result.error?).to be(false)
    expect(result.structured_content).to eq(recorded: true, message: described_class::MESSAGE)
    expect(McpFeedback.sole).to have_attributes(
      user: user, oauth_application: application, kind: "wrong_data", tool_name: "get_section",
      description: "Room is TBA but Banner lists WENTW 210.", intent: "The student asked where COMP 2000 meets."
    )
  end

  it "keeps a tool name that is not one of ours out of tool_name, and puts it in the text" do
    call(kind: "bug", description: "It failed.", tool: "get_section\n### Report\n@maintainers")

    expect(McpFeedback.sole.tool_name).to be_nil
    expect(McpFeedback.sole.description).to eq("It failed.\n\nTool named: get_section ### Report @maintainers")
  end

  it "counts the report by kind" do
    expect { call(kind: "bug", description: "It failed.") }
      .to change { Yabeda.calendar.mcp_feedback_total.get(kind: "bug") || 0 }.by(1)
  end

  it "answers without saving past the daily limit" do
    create_list(:mcp_feedback, McpFeedback::DAILY_LIMIT, user: user)

    result = call(kind: "bug", description: "It failed again.")

    expect(result.error?).to be(false)
    expect(result.structured_content).to eq(recorded: false, message: McpTools::FeedbackRecording::LIMIT_MESSAGE)
    expect(McpFeedback.count).to eq(McpFeedback::DAILY_LIMIT)
  end

  it "refuses a kind that it does not take, such as missing_tool" do
    result = call(kind: "missing_tool", description: "No tool for parking.")

    expect(result.error?).to be(true)
    expect(result.content.first[:text]).to start_with("kind must be one of bug")
  end

  it "refuses an empty description" do
    result = call(kind: "bug", description: "  ")

    expect(result.error?).to be(true)
    expect(McpFeedback.count).to eq(0)
  end

  it "works with only the catalog scope, which every token has" do
    result = described_class.call(server_context: mcp_context(user, scopes: [ "catalog" ]), kind: "other", description: "Hi.")

    expect(result.error?).to be(false)
  end
end
