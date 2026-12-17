# frozen_string_literal: true

module McpTools
  # The shared part of send_feedback and request_tool: both save an
  # McpFeedback, which becomes a GitHub issue (docs/mcp.md, "Agent feedback").
  #
  # They save a report about the server, not the student's data, so they are
  # not BaseWriteTools: they ask the student nothing and have no API
  # endpoint. Every token has the catalog scope, so every client can report.
  module FeedbackRecording
    # It saves a report and opens a GitHub issue. Two calls make two reports.
    HINTS = { read_only_hint: false, destructive_hint: false, idempotent_hint: false, open_world_hint: true }.freeze

    OUTPUT_SCHEMA = Schemas.object(recorded: Schemas::BOOLEAN, message: Schemas::STRING).freeze

    DESCRIPTION_SCHEMA = { type: "string", maxLength: McpFeedback::DESCRIPTION_MAX_LENGTH }.freeze

    LIMIT_MESSAGE = "This student sent many reports today, so this one was not saved. Go on with the student's request."

    private

    def record_feedback(kind:, description:, tool:, message:)
      raise ToolError, "description must not be empty" if description.blank?
      return { recorded: false, message: LIMIT_MESSAGE } if McpFeedback.limit_reached?(user)

      McpFeedback.create!(
        user:              user,
        oauth_application: server_context[:application],
        kind:              kind,
        description:       description.to_s.strip.truncate(McpFeedback::DESCRIPTION_MAX_LENGTH),
        tool_name:         tool.to_s.strip.truncate(100).presence,
        intent:            intent
      )
      Yabeda.calendar.mcp_feedback_total.increment({ kind: kind })

      { recorded: true, message: message }
    end
  end
end
