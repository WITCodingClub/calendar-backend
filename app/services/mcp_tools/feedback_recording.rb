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

    # A tool name that is not one of ours goes into the text, which the issue
    # fences, not into tool_name, which the issue shows as a label.
    def with_tool_note(description, tool)
      text = tool.present? && !McpTools.names.include?(tool) ? "#{description}\n\nTool named: #{tool.to_s.squish.truncate(100)}" : description
      text.truncate(McpFeedback::DESCRIPTION_MAX_LENGTH)
    end

    def record_feedback(kind:, description:, tool:, message:)
      raise ToolError, "description must not be empty" if description.blank?

      # The lock makes the count and the insert one step, so parallel calls
      # cannot pass the limit together.
      saved = user.with_lock do
        next false if McpFeedback.limit_reached?(user)

        McpFeedback.create!(
          user:              user,
          oauth_application: server_context[:application],
          kind:              kind,
          description:       with_tool_note(description.to_s.strip, tool),
          tool_name:         McpTools.names.include?(tool) ? tool : nil,
          intent:            intent
        )
      end
      return { recorded: false, message: LIMIT_MESSAGE } unless saved

      Yabeda.calendar.mcp_feedback_total.increment({ kind: kind })

      { recorded: true, message: message }
    end
  end
end
