# frozen_string_literal: true

# Prometheus metrics for the Grafana server. docs/metrics.md lists the metrics
# and explains how Prometheus reaches the exporter.
require "prometheus/client/data_stores/direct_file_store"

# Solid Queue runs its workers in processes that Puma forks, so a job metric is
# written in a different process from the one that serves the exporter. The
# file store shares the values between those processes. Specs keep the default
# in-memory store.
unless Rails.env.test?
  metrics_dir = ENV.fetch("PROMETHEUS_DATA_DIR") { Rails.root.join("tmp", "prometheus").to_s }
  FileUtils.mkdir_p(metrics_dir)
  Prometheus::Client.config.data_store = Prometheus::Client::DataStores::DirectFileStore.new(dir: metrics_dir)
end

# Health checks run every few seconds and would drown out the real requests.
Yabeda::Rails.config.ignore_actions = [ "Rails::HealthController#show", "OkComputer::OkComputerController#show" ]

Yabeda::ActiveJob.install!

Yabeda.configure do
  group :calendar

  counter :extension_events_total,
          comment: "Anonymous usage events that the browser extension sends.",
          tags: %i[event version browser]

  counter :csp_reports_total,
          comment: "Content Security Policy violation reports from browsers, by directive.",
          tags: %i[directive]

  counter :api_legacy_requests_total,
          comment: "Requests to an old API path in config/routes/api/legacy.rb, by path.",
          tags: %i[route]

  counter :rate_limited_total,
          comment: "Requests that a Rack::Attack throttle refused with 429, by throttle.",
          tags: %i[throttle]

  counter :errors_reported_total,
          comment: "Errors that reach Rails.error, handled (rescued and reported) or not.",
          tags: %i[error_class handled severity source]

  counter :banner_requests_total,
          comment: "Requests to Banner (LeopardWeb), by outcome (Catalog::BannerThrottle).",
          tags: %i[outcome]

  counter :mcp_tool_calls_total,
          comment: "MCP tool calls, by tool and result (docs/mcp.md).",
          tags: %i[tool status]

  counter :mcp_feedback_total,
          comment: "Reports that AI clients sent with the send_feedback MCP tool, by kind (docs/mcp.md).",
          tags: %i[kind]

  counter :mcp_scope_denials_total,
          comment: "MCP tool calls refused for a missing scope, by scope and answer: " \
                   "step_up (HTTP 403) or tool_error (docs/mcp.md).",
          tags: %i[scope mode]

  counter :bulk_calendar_syncs_total,
          comment: "Calendar syncs in a bulk batch, by reason and result: completed or failed " \
                   "(CourseCalendars::BulkSyncFinishedJob).",
          tags: %i[reason result]

  counter :schedule_builder_busy_total,
          comment: "Schedule searches refused because every slot was in use, by surface: api or mcp " \
                   "(Catalog::ScheduleOptions::Slots).",
          tags: %i[surface]

  counter :oauth_clients_registered_total,
          comment: "OAuth clients that MCP clients registered at /api/oauth/register.",
          tags: []

  gauge :users, comment: "Accounts in the database.", aggregation: :most_recent
  gauge :active_sessions, comment: "Sessions that are not revoked or expired.", aggregation: :most_recent
  gauge :course_calendars, comment: "Course calendars that the app syncs, by provider.", tags: %i[provider], aggregation: :most_recent
  gauge :google_calendars, comment: "Google calendars that the app syncs. The google row of course_calendars, kept for old dashboards.",
                           aggregation: :most_recent
  gauge :jobs, comment: "Solid Queue jobs, by state.", tags: %i[state], aggregation: :most_recent

  collect { AppMetrics.collect }
end
