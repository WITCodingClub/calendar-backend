# frozen_string_literal: true

# Route helpers outside a request (models, serializers, MCP tools) use the
# host of the environment.
Rails.application.routes.default_url_options = Rails.application.config.action_controller.default_url_options
