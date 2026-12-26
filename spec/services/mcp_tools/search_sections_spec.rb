# frozen_string_literal: true

require "rails_helper"

RSpec.describe McpTools::SearchSections do
  let(:user) { create(:user) }
  let(:term) { create(:term) }

  def call(**arguments) = described_class.call(server_context: mcp_context(user), **arguments)

  it "searches one term with the catalog filters" do
    match = create(:course, term: term, subject: "MATH", title: "Calculus")
    create(:course, term: term, subject: "COMP", title: "Programming")
    create(:course, subject: "MATH", title: "Calculus")

    result = call(term_uid: term.uid, subject: [ "MATH" ])

    expect(result.structured_content[:meta][:total_count]).to eq(1)
    expect(result.structured_content[:sections].pluck(:crn)).to eq([ match.crn ])
  end

  it "pages the results the same as the REST API" do
    create_list(:course, 3, term: term)

    result = call(term_uid: term.uid, page: 2, per_page: 2)

    expect(result.structured_content[:meta]).to eq(page: 2, per_page: 2, total_count: 3, total_pages: 2)
    expect(result.structured_content[:sections].size).to eq(1)
  end

  it "refuses a semantic search when the token's budget is used up" do
    allow(Rack::Attack).to receive(:semantic_search_throttled?).and_return(true)

    result = described_class.call(server_context: mcp_context(user, request: ActionDispatch::Request.new(Rack::MockRequest.env_for("/api/mcp", method: "POST"))),
                                  term_uid: term.uid, q: "machine learning", semantic: true)

    expect(result.content.first[:text]).to start_with("Too many semantic searches.")
  end

  it "does not count a semantic search with no words" do
    allow(Rack::Attack).to receive(:semantic_search_throttled?)

    described_class.call(server_context: mcp_context(user, request: ActionDispatch::Request.new(Rack::MockRequest.env_for("/api/mcp", method: "POST"))), term_uid: term.uid, semantic: true)

    expect(Rack::Attack).not_to have_received(:semantic_search_throttled?)
  end

  it "returns a tool error for a bad filter value" do
    result = call(term_uid: term.uid, begins_after: "noon")

    expect(result.error?).to be(true)
    expect(result.content.first[:text]).to include("Invalid time")
  end

  it "returns a tool error when there is no current term" do
    allow(Term).to receive(:current).and_return(nil)

    expect(call.content.first[:text]).to include("There is no current term")
  end
end
