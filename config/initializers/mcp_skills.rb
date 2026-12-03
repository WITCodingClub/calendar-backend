# frozen_string_literal: true

# Loads the MCP skills at boot when code does not reload (McpTools::Skills).
Rails.application.config.after_initialize do
  McpTools::Skills.preload! unless Rails.application.config.enable_reloading
end
