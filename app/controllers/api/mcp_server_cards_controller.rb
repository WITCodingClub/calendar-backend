# frozen_string_literal: true

module Api
  # GET /api/mcp/server-card: the MCP Server Card (SEP-2127). It is public
  # metadata, so it needs no token, and a client or a proxy can cache it for
  # an hour. The ETag lets a client ask again with If-None-Match and get 304.
  class McpServerCardsController < BaseController
    CACHE_AGE = 1.hour

    def show
      card = Discovery::McpServerCardSerializer.new(url_options).as_json
      expires_in CACHE_AGE, public: true
      # Rack::Cors sets it only for a request with an Origin. A cache that
      # ignores Vary could keep a copy without it and give that to a browser.
      response.headers["Access-Control-Allow-Origin"] = "*"
      return unless stale?(etag: card, public: true)

      render json: card, content_type: Discovery::McpServerCardSerializer::MEDIA_TYPE
    end
  end
end
