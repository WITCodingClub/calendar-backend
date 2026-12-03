# frozen_string_literal: true

module Discovery
  # The AI Catalog at /.well-known/ai-catalog.json (docs/mcp.md, "Server
  # Card"). It points an agent that knows only the host name at the MCP
  # Server Card.
  class AiCatalogSerializer
    include Rails.application.routes.url_helpers

    MEDIA_TYPE = "application/ai-catalog+json"

    def initialize(url_options)
      @url_options = url_options
    end

    attr_reader :url_options

    def as_json(*)
      {
        specVersion: "1.0",
        entries:     [
          {
            identifier: "urn:air:witcc.dev:mcp:calendar",
            type:       McpServerCardSerializer::MEDIA_TYPE,
            url:        api_mcp_server_card_url
          }
        ]
      }
    end
  end
end
