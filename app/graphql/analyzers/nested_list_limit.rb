# frozen_string_literal: true

module Analyzers
  # Limits how deep a query can nest a field that leads back to its own type.
  #
  # The complexity of a plain list counts its fields once, not once for each
  # item. Each item of `similar` and `unlocks` runs its own database query, so
  # each level that nests inside itself multiplies the queries, and the cost and
  # depth limits do not see it. This analyzer runs before any field resolves.
  class NestedListLimit < GraphQL::Analysis::Analyzer
    # Field name => how many times it can appear on one path.
    LIMITS = { "similar" => 1, "unlocks" => 2 }.freeze

    def initialize(query)
      super
      @depth = Hash.new(0)
      @too_deep = nil
    end

    def on_enter_field(node, _parent, visitor)
      return unless LIMITS.key?(node.name)

      @depth[node.name] += 1
      @too_deep ||= node.name if @depth[node.name] > LIMITS[node.name] && !visitor.skipping?
    end

    def on_leave_field(node, _parent, _visitor)
      @depth[node.name] -= 1 if LIMITS.key?(node.name)
    end

    def result
      return unless @too_deep

      GraphQL::AnalysisError.new(
        "A query can use `#{@too_deep}` at most #{LIMITS[@too_deep]} time(s) on one path.",
        extensions: { "code" => "NESTED_LIST_TOO_DEEP" }
      )
    end
  end
end
