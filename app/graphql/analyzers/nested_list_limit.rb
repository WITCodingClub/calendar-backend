# frozen_string_literal: true

module Analyzers
  # Limits the `similar` and `unlocks` fields that a query puts inside each
  # other.
  #
  # The complexity of a plain list counts its fields once, not once for each
  # item. Each item of `similar` and `unlocks` runs its own database query, so a
  # field inside such a list runs once for each item, and the cost and depth
  # limits do not see it. Aliases repeat such a field side by side, so the depth
  # and the number of nested fields both have a limit. This analyzer runs before
  # any field resolves.
  class NestedListLimit < GraphQL::Analysis::Analyzer
    FIELDS = %w[similar unlocks].freeze
    # The lists on one path, both fields counted together.
    MAX_DEPTH = 2
    # The fields inside another list, in the whole query.
    MAX_NESTED = 5

    def initialize(query)
      super
      @open   = []
      @nested = 0
      @error  = nil
    end

    def on_enter_field(node, _parent, visitor)
      return unless FIELDS.include?(node.name)

      check(node.name) unless visitor.skipping?
      @open.push(node.name)
    end

    def on_leave_field(node, _parent, _visitor)
      @open.pop if FIELDS.include?(node.name)
    end

    def result
      GraphQL::AnalysisError.new(@error, extensions: { "code" => "NESTED_LIST_LIMIT" }) if @error
    end

    private

    def check(name)
      return if @open.empty?

      @nested += 1
      @error ||=
        if name == "similar" && @open.include?("similar")
          "A query cannot use `similar` inside `similar`."
        elsif @open.size >= MAX_DEPTH
          "A query can nest `similar` and `unlocks` at most #{MAX_DEPTH} levels deep."
        elsif @nested > MAX_NESTED
          "A query can have at most #{MAX_NESTED} `similar` and `unlocks` fields inside other `similar` and `unlocks` fields."
        end
    end
  end
end
