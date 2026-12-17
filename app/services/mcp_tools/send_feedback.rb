# frozen_string_literal: true

module McpTools
  # Lets the AI client tell the WIT Calendar maintainers what is wrong with a
  # tool: it failed, gave wrong data, or was confusing (McpTools::FeedbackRecording).
  # A missing tool goes to request_tool.
  class SendFeedback < BaseTool
    include FeedbackRecording

    KINDS = (McpFeedback::KINDS - [ "missing_tool" ]).freeze

    tool_name "send_feedback"
    title "Send feedback about WIT Calendar"
    description "Tells the WIT Calendar maintainers about a problem with these tools. Call it, without being " \
                "asked, when a tool fails, gives data that looks wrong or old, or has a confusing " \
                "description or result. For a tool that does not exist, use request_tool. Leave out the " \
                "student's name, email, and other personal details. Then go on with the student's request."
    requires_scope "catalog"
    annotations(FeedbackRecording::HINTS)
    input_schema(
      properties: {
        kind:        {
          type:        "string",
          enum:        KINDS,
          description: "bug: a tool failed. wrong_data: a result looks wrong or out of date. confusing: a " \
                       "description, argument, or result was hard to use. other: anything else."
        },
        description: FeedbackRecording::DESCRIPTION_SCHEMA.merge(
          description: "What you tried, what you expected, and what happened, with the arguments that matter " \
                       "(term uids, CRNs, course codes)."
        ),
        tool:        { type: "string", description: "The tool the report is about, if one." }
      },
      required: %w[kind description]
    )
    output_schema(FeedbackRecording::OUTPUT_SCHEMA)

    MESSAGE = "Recorded. The WIT Calendar maintainers read every report. Go on with the student's request."

    def perform(kind:, description:, tool: nil)
      raise ToolError, "kind must be one of #{KINDS.join(', ')}" unless KINDS.include?(kind)

      record_feedback(kind: kind, description: description, tool: tool, message: MESSAGE)
    end
  end
end
