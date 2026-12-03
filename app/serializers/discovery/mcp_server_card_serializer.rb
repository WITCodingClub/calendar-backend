# frozen_string_literal: true

module Discovery
  # The MCP Server Card at /api/mcp/server-card (SEP-2127, docs/mcp.md,
  # "Server Card"). A client reads it before it connects, to learn where the
  # server is and which protocol versions it speaks. It names no tools: those
  # change with the token, so a client lists them after it connects.
  #
  # The values must agree with what the server says when a client connects
  # (serverInfo in McpTools::Server) and with server.json for the MCP
  # Registry. spec/requests/api/mcp_server_cards_spec.rb checks both.
  class McpServerCardSerializer
    include Rails.application.routes.url_helpers

    SCHEMA = "https://static.modelcontextprotocol.io/schemas/v1/server-card.schema.json"
    MEDIA_TYPE = "application/mcp-server-card+json"
    REPOSITORY = { url: "https://github.com/WITCodingClub/calendar-backend", source: "github" }.freeze

    def initialize(url_options)
      @url_options = url_options
    end

    attr_reader :url_options

    def as_json(*)
      {
        "$schema":   SCHEMA,
        name:        McpTools::Server::REGISTRY_NAME,
        version:     VersionService.current_version.to_s,
        title:       "WIT Calendar",
        description: McpTools::Server::DESCRIPTION,
        websiteUrl:  mcp_docs_url,
        repository:  REPOSITORY,
        icons:       [ { src: "#{root_url.chomp('/')}/icon.png", mimeType: "image/png", sizes: [ "180x180" ] } ],
        remotes:     [
          {
            type:                      "streamable-http",
            url:                       api_mcp_url,
            supportedProtocolVersions: MCP::Configuration::SUPPORTED_STABLE_PROTOCOL_VERSIONS
          }
        ]
      }
    end
  end
end
