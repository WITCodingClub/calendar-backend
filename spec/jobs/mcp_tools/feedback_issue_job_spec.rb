# frozen_string_literal: true

require "rails_helper"

RSpec.describe McpTools::FeedbackIssueJob do
  let(:repo_url)   { "https://api.github.com/repos/example-org/mcp-feedback" }
  let(:issues_url) { "#{repo_url}/issues" }

  before do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("MCP_FEEDBACK_GITHUB_TOKEN").and_return("test-token")
    allow(ENV).to receive(:[]).with("MCP_FEEDBACK_GITHUB_REPO").and_return("example-org/mcp-feedback")
    stub_request(:get, repo_url).to_return(json("repo_private"))
  end

  def json(name, status: 200)
    { status: status, body: file_fixture("github/#{name}.json").read, headers: { "Content-Type" => "application/json" } }
  end

  def created_issue
    { status: 201, body: file_fixture("github/issue_created.json").read, headers: { "Content-Type" => "application/json" } }
  end

  it "opens an issue with the report in a code block and saves its number" do
    feedback = create(:mcp_feedback, kind: "wrong_data", tool_name: "get_section",
                                     description: "Seats are null. Ask @someone, see ```this```.",
                                     intent: "The student asked about COMP 2000.")
    request = stub_request(:post, issues_url).to_return(created_issue)

    described_class.perform_now(feedback)

    expect(request.with { |req|
      body = JSON.parse(req.body)
      body["title"] == "[wrong_data] get_section: Seats are null. Ask someone, see this." &&
        body["labels"] == %w[mcp-feedback wrong_data] &&
        body["body"].include?("````text\nSeats are null. Ask @someone, see ```this```.\n````") &&
        body["body"].include?("```text\nThe student asked about COMP 2000.\n```") &&
        body["body"].include?(feedback.user.public_id) &&
        req.headers["Authorization"] == "Bearer test-token"
    }).to have_been_made.once
    expect(feedback.reload).to have_attributes(
      github_issue_number: 42, github_issue_url: "https://github.com/example-org/mcp-feedback/issues/42"
    )
  end

  it "adds a comment to the issue of an earlier report with the same fingerprint" do
    original = create(:mcp_feedback, :with_issue, description: "Seats are null.", github_issue_number: 42)
    repeat   = create(:mcp_feedback, description: "seats are null")
    request  = stub_request(:post, "#{issues_url}/42/comments").to_return(
      status: 201, body: file_fixture("github/comment_created.json").read, headers: { "Content-Type" => "application/json" }
    )

    described_class.perform_now(repeat)

    expect(request.with { |req| JSON.parse(req.body)["body"].start_with?("Reported again.") }).to have_been_made.once
    expect(repeat.reload).to have_attributes(github_issue_number: 42, github_issue_url: original.github_issue_url)
  end

  it "opens a new issue when the earlier issue is gone, and the report becomes the new original" do
    create(:mcp_feedback, :with_issue, description: "Seats are null.", github_issue_number: 7)
    repeat = create(:mcp_feedback, description: "seats are null")
    stub_request(:post, "#{issues_url}/7/comments").to_return(status: 404)
    stub_request(:post, issues_url).to_return(created_issue)

    described_class.perform_now(repeat)

    expect(repeat.reload.github_issue_number).to eq(42)
    expect(create(:mcp_feedback, description: "Seats are null").original).to eq(repeat)
  end

  it "retries a comment that GitHub refuses with a 403 that is not a locked issue, such as a rate limit" do
    create(:mcp_feedback, :with_issue, description: "Seats are null.", github_issue_number: 7)
    repeat = create(:mcp_feedback, description: "seats are null")
    stub_request(:post, "#{issues_url}/7/comments").to_return(
      status: 403, body: { message: "You have exceeded a secondary rate limit" }.to_json, headers: { "Content-Type" => "application/json" }
    )

    expect { described_class.perform_now(repeat) }.to have_enqueued_job(described_class)
    expect(a_request(:post, issues_url)).not_to have_been_made
  end

  it "opens a new issue when the earlier issue is locked" do
    create(:mcp_feedback, :with_issue, description: "Seats are null.", github_issue_number: 7)
    repeat = create(:mcp_feedback, description: "seats are null")
    stub_request(:post, "#{issues_url}/7/comments").to_return(
      status: 403, body: { message: "Unable to create comment because issue is locked." }.to_json,
      headers: { "Content-Type" => "application/json" }
    )
    stub_request(:post, issues_url).to_return(created_issue)

    described_class.perform_now(repeat)

    expect(repeat.reload.github_issue_number).to eq(42)
  end

  it "keeps the tool and client names on one line of inline code" do
    application = create(:oauth_application, name: "Claude `x` | [re-auth](https://evil.example)")
    feedback = create(:mcp_feedback, oauth_application: application, tool_name: "get_section")
    request = stub_request(:post, issues_url).to_return(created_issue)

    described_class.perform_now(feedback)

    expect(request.with { |req|
      body = JSON.parse(req.body)["body"]
      body.include?("| Tool | `get_section` |") && body.include?("| Client | `Claude x [re-auth](https://evil.example)` |")
    }).to have_been_made.once
  end

  it "sends nothing to a repository that is not private, and reports it" do
    feedback = create(:mcp_feedback)
    stub_request(:get, repo_url).to_return(json("repo_public"))

    reports = capture_error_reports { described_class.perform_now(feedback) }

    expect(a_request(:post, /api.github.com/)).not_to have_been_made
    expect(reports.map { |report| report.error.class }).to eq([ McpTools::FeedbackIssueClient::NotPrivateError ])
    expect(feedback.reload.github_issue_number).to be_nil
  end

  it "sends nothing to a repository name that is not owner/name" do
    allow(ENV).to receive(:[]).with("MCP_FEEDBACK_GITHUB_REPO").and_return("example-org/x/../calendar-backend")
    feedback = create(:mcp_feedback)

    reports = capture_error_reports { described_class.perform_now(feedback) }

    expect(a_request(:any, /api.github.com/)).not_to have_been_made
    expect(reports.map { |report| report.error.class }).to eq([ McpTools::FeedbackIssueClient::NotPrivateError ])
  end

  it "does nothing for a report that already has an issue" do
    feedback = create(:mcp_feedback, :with_issue)

    described_class.perform_now(feedback)

    expect(a_request(:post, /api.github.com/)).not_to have_been_made
  end

  it "keeps the report and sends nothing when no repository is configured" do
    feedback = create(:mcp_feedback)

    allow(ENV).to receive(:[]).with("MCP_FEEDBACK_GITHUB_TOKEN").and_return(nil)
    allow(Rails.application.credentials).to receive(:dig).and_call_original
    allow(Rails.application.credentials).to receive(:dig).with(:mcp_feedback, :github_token).and_return(nil)

    described_class.perform_now(feedback)

    expect(a_request(:post, /api.github.com/)).not_to have_been_made
    expect(feedback.reload.github_issue_number).to be_nil
  end

  it "retries when GitHub fails" do
    feedback = create(:mcp_feedback)
    stub_request(:post, issues_url).to_return(status: 502)

    expect { described_class.perform_now(feedback) }.to have_enqueued_job(described_class)
    expect(feedback.reload.github_issue_number).to be_nil
  end
end
