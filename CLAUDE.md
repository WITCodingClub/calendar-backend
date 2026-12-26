# CLAUDE.md

Rails 8 app that scrapes WIT course data and syncs it to Google Calendar. Specs use RSpec.

`docs/architecture.md` gives the rules for where code goes. Read it before you add a service, a job, or a controller.

## Commands

- Run specs with `bin/spec [rspec arguments]`, also in a new worktree. It builds the CSS, sets `HASHID_SALT`, and gives each worktree its own prepared test database.
- Put `RAILS_ENV=test` before every `bin/rails db:*` command that is for a test database. Without it, `db:schema:load`, `db:reset`, `db:setup`, and `db:drop` erase `calendar_development`, which all worktrees share. `POSTGRES_TEST_DATABASE` alone does not select the test environment.
- Push a new branch by name: `git push -u origin <branch>:<branch>`. A branch made from `origin/main` can track it, and then a plain `git push` can go to `main`, which deploys.
- Do not connect to production (`ssh alastor`, its database, its containers), also not to read. Give the maintainer one complete `! ssh alastor '...'` command to run in the session, and say what you will do with the output. `docs/deploy.md` ("Read production data") has the forms.
- Find the source of a gem with `bundle show <gem>`, or for code without a bundle with `ls -d "$(gem env gemdir)"/gems/<gem>-*` from this checkout. Do not run `find` on `/` or the home folder: it reads the whole disk for minutes and slows every other session.
- A green Deploy run does not prove that a commit is live. A run whose commit `main` has passed skips itself and is still green. Read the log of the run before you say that a change is live: `gh run view <id> --log`.

## Admin controllers

- Every action in an `Admin::` controller calls `authorize` or `skip_authorization`. `Admin::ApplicationController` runs `verify_authorized` after each action, and `spec/requests/admin/authorization_spec.rb` requests every admin route to check it.
- Use `skip_authorization` only for an action with no record that another check already guards. Add a one-line comment that says why. `policy_scope` alone does not count: call `authorize` as well.

## Dashboard controllers

- Every action in a `Dashboard::` controller calls `authorize` or `skip_authorization`. `Dashboard::ApplicationController` runs `verify_authorized` after each action, and `spec/requests/dashboard/authorization_spec.rb` requests every dashboard route to check it.
- When a new route takes an `:id` param, add the record it finds to the `ids` map in that spec. With a fake id, the lookup halts the request and the check does not run.

## API controllers

- Every API controller inherits from `Api::BaseController`. The base requires no token.
- A controller that needs a signed-in user calls `authenticate_with_token` (all actions) or `authenticate_with_token except: [ ... ]` as its first callback.
- `spec/requests/api/authentication_spec.rb` sends a request with no token to every `/api` route. A route must answer 401, unless its action is in `PUBLIC_ACTIONS`. Add a new public action to that list.
- When an extension API path changes, keep the old path in `config/routes/api/legacy.rb`. Remove it when `calendar_api_legacy_requests_total` for that path stays at zero after the extension release that stops calling it.
- Render every API error with `render_error message, status: :not_found` (from `Api::ErrorRendering`). The body is `{ error, code }`. Pass `code:` only when a client needs a code more specific than the status gives.

## MCP tools

- Every MCP tool names the OAuth scope it needs with `requires_scope`, from `McpTools::Scopes`. A read tool inherits `McpTools::BaseTool`. A tool that changes data inherits `McpTools::BaseWriteTool`, changes only the signed-in student's own data, and has a matching API endpoint. A tool that reaches other people gets its own scope. `docs/mcp.md` gives the steps to add one.
- An MCP tool uses the same Flipper flag as its matching API endpoint: call `requires_flag` with the flag from `FeatureFlags`. The scope is still needed. A flag-off call gets a tool error; `tools/list` still shows the tool to every token.
- A tool that reads a user's record calls `authorize` with the same policy as the matching API endpoint.
- Raise `McpTools::ToolError` for a bad argument. The client gets the message as a tool error.
- Each catalog tool matches a public catalog endpoint (the table in `docs/mcp.md`). When a catalog endpoint or filter changes, change the tool in the same PR. Put shared logic in the `Catalog::` query objects, not in a controller.

## Errors

- A rescue that swallows an error (it logs, returns a fallback, or continues) reports it: `Rails.error.report(e, handled: true, context: { user_id: user.id })`. Put ids in the context, never tokens or personal data.
- A rescue that raises the error again does not report it. The request and job executors report every error that leaves a request or a job.
- `ErrorReportSubscriber` counts each report in `calendar_errors_reported_total` and logs it. See `docs/metrics.md`.

## Caching

- `Rails.cache` is Solid Cache in production and `:null_store` in specs. A spec that checks a cache sets `Rails.cache` to a `MemoryStore` in an `around` block.
- A cache of records clears in an `after_commit` on the model, and has a TTL for writes that skip callbacks (`insert_all!`, `update_all`). Examples: `Term.current` and `UniversityCalendarEvent.no_class_spans_between`.
- Cache plain values (ids, times, hashes), not records. A record in the cache breaks when a column changes.
- Memoize a value for one request or one job in `Current`. Rails resets it at the end of each.

## Jobs

- A job with `limits_concurrency` names its group with a `CONCURRENCY_GROUP` string constant. Never change that string: Solid Queue puts it in every lock key, and jobs in the queue hold locks under it. `spec/jobs/concurrency_groups_spec.rb` checks this.
- To rename a job class, leave a file at the old path that defines the old name, for example `OldNameJob = Domain::NewNameJob`. Jobs that were in the queue before the deploy still run. Change the enqueue calls and `config/recurring.yml` in the same PR. Remove the alias when `bin/rails jobs:unknown_class_names` on production lists no job with the old name.

## Migrations

- Every new migration must pass strong_migrations (`config/initializers/strong_migrations.rb`). Use `safety_assured` only with a comment that says why the step is safe.
- Put data backfills in rake tasks, not in schema migrations. Production runs `bin/rails db:prepare` before the new container starts, while the old container still serves (`docs/deploy.md`). A slow migration delays the deploy, and a failing one blocks it. The one exception: a cleanup that a later step in the same migration needs, such as removing orphan rows before `validate_foreign_key`.
- Add a foreign key in two migrations: `add_foreign_key ..., validate: false`, then `validate_foreign_key`.

## Specs

### Test data

- Build records with factory_bot: `create(:course, term: term)`, `build(:user)`, `create_list(:enrollment, 3)`. Factories live in `spec/factories/`, one file per model.
- Pass only the attributes the example reads or asserts on. The factory fills the rest.
- In factories, use Faker for values no example checks, and `sequence` for unique columns.
- When the same attribute set repeats across specs, add a trait (`create(:user, :unconfirmed)`).
- `spec/factories_spec.rb` builds and saves every factory and trait. A new factory or trait must pass it.
- Migration specs in `spec/migrations/` build rows by hand, because factories follow today's models, not the schema at the migration. Records owned by gems, such as `SolidQueue::Job`, are also built by hand.

### Model specs

- Cover every association, validation, and enum that the model declares with shoulda-matchers one-liners: `it { is_expected.to belong_to(:term) }`.
- `validate_uniqueness_of` needs a saved subject: `subject { create(:course) }`.
- A cross-field or custom validation gets a normal example, with a comment that says why no matcher covers it.

### Outside HTTP

- WebMock blocks every real network request in specs (`spec/support/webmock.rb`). A spec that reaches a real host fails with `WebMock::NetConnectNotAllowedError`.
- Stub at the HTTP boundary with `stub_request`, so the real client code runs: `stub_request(:post, url).to_return(status: 200, body: file_fixture("rate_my_professor/<case>.json").read)`.
- In a service's own spec, stub the HTTP request, not the service's methods. A job spec that only calls a service may stub the service class.
- Put response bodies in `spec/fixtures/files/<service>/`. Write synthetic data in the shape of the real response. The repo is public, so fixtures hold no real names, emails, or tokens.
- The admin layout requests the latest GitHub release on every render. Admin request specs stub that request.

### System specs

- Test JavaScript, such as a Stimulus controller, with a system spec in `spec/system/`. It runs the page in headless Chrome through Cuprite (`spec/support/system.rb`). The repo has no Node test runner.
- Chrome must be installed. Cuprite finds it. Set `BROWSER_PATH` to use a different binary, and `HEADFUL=1` to watch the browser.
- Do not use `sleep` to wait for a timer. Wait for a second element with the same timeout to go away, as `spec/system/flash_messages_spec.rb` does.
- Find an icon button by its `aria-label`: `click_button("Dismiss")`.
- A failing system spec saves a screenshot to `tmp/capybara/`. CI uploads it as the `capybara-screenshots` artifact.

### Fixture leakage

A spec that declares `fixtures :buildings` inserts those rows outside the test transaction, so they stay for the rest of the run. Buildings have unique `name` and `abbreviation` columns. Give buildings in a spec names and abbreviations that `spec/fixtures/buildings.yml` does not use. The building factory uses `FCT` names for this reason. A spec that fails only in the full run usually hits this.

### Running specs

- Run the full suite with `bin/parallel-rspec`. It builds the CSS, makes its own databases and splits the specs over several processes, so it needs no setup and no `POSTGRES_TEST_DATABASE`. It prints only the failures; the full logs are in `tmp/parallel-rspec/`. A second run in another worktree waits for the first, so give the command a timeout of 10 minutes. Use `bundle exec rspec <file>` for single files.
- The test database connection comes from `POSTGRES_HOST`, `POSTGRES_PORT`, `POSTGRES_USER`, and `POSTGRES_PASSWORD`.
- `bin/spec` does the setup below. Without it: set `HASHID_SALT` to any value (or boot needs `config/master.key`), run `bin/rails tailwindcss:build` in a new worktree (or request specs fail), and set `POSTGRES_TEST_DATABASE` to a name of your own (or two worktrees collide on `calendar_test`).
- The full suite takes minutes. Run it once, in the background, and write the output to a file (`bin/spec > tmp/rspec.log 2>&1`). Read the failures from that file. Do not run the suite again to see output that a pipe to `tail` or `grep` cut off.
- After a failed run, use `bin/spec --only-failures` until it passes. Then run the full suite one more time.
- The test database needs the `vector` extension (`brew install pgvector`). Without it, `db:test:prepare` fails on the embedding columns. See `docs/embeddings.md`.
- CI runs the same suite with `bin/ci-rspec`: one process and one database for each core. It needs `DATABASE_URL`, so use `bin/spec` locally.
- A local run measures no coverage, because SimpleCov adds about 20% CPU time. To find untested code, run once with `COVERAGE=1` and read `coverage/index.html`.
- When `CI` is set, SimpleCov fails the run if line or branch coverage drops below the floor in `spec/spec_helper.rb`. When a PR raises coverage, raise the floor to the new value, rounded down.
