# frozen_string_literal: true

# Keeps the rows where each word of the query is in one of the columns. A % or
# _ in a word matches itself, not any characters. The columns are SQL from the
# caller, never from a request.
module WordSearch
  def self.call(relation, query, *columns)
    condition = columns.map { |column| "#{column} ILIKE :pattern" }.join(" OR ")

    query.to_s.split.reduce(relation) do |scope, word|
      scope.where(condition, pattern: "%#{ActiveRecord::Base.sanitize_sql_like(word)}%")
    end
  end
end
