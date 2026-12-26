# These steps match .github/workflows/ci.yml, but the gem audit runs each time
# here. The test steps need
# HASHID_SALT and the POSTGRES_* variables (see CLAUDE.md).

CI.run do
  step "Style: Ruby", "bin/rubocop"

  step "Style: ERB", "npx --yes @herb-tools/linter"

  step "Security: Gem audit", "bin/bundler-audit"
  step "Security: Importmap audit", "bin/importmap audit"
  step "Security: Brakeman code analysis", "bin/brakeman --quiet --no-pager --exit-on-warn --exit-on-error"

  step "Boot: Zeitwerk check", "bin/rails zeitwerk:check"

  # Builds the CSS and prepares its own databases.
  step "Tests: RSpec", "bin/parallel-rspec"
end
