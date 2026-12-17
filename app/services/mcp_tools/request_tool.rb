# frozen_string_literal: true

module McpTools
  # Lets the AI client ask for a tool that WIT Calendar does not have
  # (McpTools::FeedbackRecording). Each request is a backlog item: a
  # McpFeedback of kind missing_tool, and a GitHub issue.
  class RequestTool < BaseTool
    include FeedbackRecording

    tool_name "request_tool"
    title "Request a WIT Calendar tool"
    description "Asks the WIT Calendar maintainers for a tool that does not exist. Call it, without being " \
                "asked, when the student needs Wentworth data or an action that no tool gives. It does not " \
                "do the task. Leave out personal details."
    requires_scope "catalog"
    annotations(FeedbackRecording::HINTS)
    input_schema(
      properties: {
        description: FeedbackRecording::DESCRIPTION_SCHEMA.merge(
          description: "What the tool would do, and what the student asked that needs it."
        )
      },
      required: %w[description]
    )
    output_schema(FeedbackRecording::OUTPUT_SCHEMA)

    MESSAGE = "Recorded. This tool does not exist yet. Go on with the tools you have."

    def perform(description:)
      record_feedback(kind: "missing_tool", description: description, tool: nil, message: MESSAGE)
    end
  end
end
