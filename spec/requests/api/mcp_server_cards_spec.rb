# frozen_string_literal: true

require "rails_helper"

RSpec.describe "MCP Server Card", type: :request do
  let(:registry) { JSON.parse(Rails.root.join("server.json").read) }

  # parsed_body reads only application/json, not the Server Card and AI
  # Catalog media types.
  def body = JSON.parse(response.body)

  describe "GET /api/mcp/server-card" do
    it "answers without a token, with the Server Card media type" do
      get "/api/mcp/server-card"

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("application/mcp-server-card+json")
      expect(body["$schema"]).to eq("https://static.modelcontextprotocol.io/schemas/v1/server-card.schema.json")
    end

    it "gives the same identity as server.json for the MCP Registry" do
      get "/api/mcp/server-card"

      card = body
      expect(card.slice("name", "title", "repository")).to eq(registry.slice("name", "title", "repository"))
      expect(card["description"].length).to be <= 100
      expect(card.dig("icons", 0)).to include("mimeType" => "image/png", "sizes" => [ "180x180" ])
    end

    it "points at the endpoint on this host, with the protocol versions the server speaks" do
      get "/api/mcp/server-card"

      remote = body.dig("remotes", 0)
      expect(remote).to include("type" => "streamable-http", "url" => "http://example.com/api/mcp")
      expect(remote["supportedProtocolVersions"]).to include("2026-07-28", "2025-11-25")
    end

    it "gives the same version and description as serverInfo at initialize" do
      token = create(:oauth_access_token, resource_owner_id: create(:user).id)
      post "/api/mcp", params: { jsonrpc: "2.0", id: 1, method: "initialize",
                                 params: { protocolVersion: "2025-11-25", capabilities: {}, clientInfo: { name: "spec", version: "1" } } }.to_json,
                       headers: { "Content-Type" => "application/json", "Accept" => "application/json, text/event-stream",
                                  "Authorization" => "Bearer #{token.plaintext_token}" }
      server_info = response.parsed_body.dig("result", "serverInfo")

      get "/api/mcp/server-card"

      expect(body.slice("version", "title", "description"))
        .to eq(server_info.slice("version", "title", "description"))
    end

    it "lets a client and a proxy cache it, and answers 304 to a matching ETag" do
      get "/api/mcp/server-card"

      expect(response.headers["Cache-Control"]).to include("public", "max-age=3600")
      etag = response.headers["ETag"]
      expect(etag).to be_present

      get "/api/mcp/server-card", headers: { "If-None-Match" => etag }
      expect(response).to have_http_status(:not_modified)
    end

    it "sends the CORS header also to a request with no Origin, so a cached copy works for every origin" do
      get "/api/mcp/server-card"

      expect(response.headers["Access-Control-Allow-Origin"]).to eq("*")
    end

    it "lets a page on any origin read it and its ETag" do
      get "/api/mcp/server-card", headers: { "Origin" => "https://example.org" }

      expect(response.headers["Access-Control-Allow-Origin"]).to eq("*")
      expect(response.headers["Access-Control-Expose-Headers"]).to include("ETag")
    end
  end

  describe "GET /.well-known/ai-catalog.json" do
    it "lets a page on any origin read it, with or without an Origin header" do
      get "/.well-known/ai-catalog.json", headers: { "User-Agent" => "curl/8.7.1", "Origin" => "https://example.org" }
      expect(response.headers["Access-Control-Allow-Origin"]).to eq("*")

      get "/.well-known/ai-catalog.json", headers: { "User-Agent" => "curl/8.7.1" }
      expect(response.headers["Access-Control-Allow-Origin"]).to eq("*")
    end

    it "points at the Server Card" do
      get "/.well-known/ai-catalog.json", headers: { "User-Agent" => "curl/8.7.1" }

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("application/ai-catalog+json")
      expect(body).to eq(
        "specVersion" => "1.0",
        "entries"     => [
          { "identifier" => "urn:air:witcc.dev:mcp:calendar", "type" => "application/mcp-server-card+json",
            "url" => "http://example.com/api/mcp/server-card" }
        ]
      )
    end
  end
end
