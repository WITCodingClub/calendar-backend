require "active_support/core_ext/integer/time"

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Make code changes take effect immediately without server restart.
  config.enable_reloading = true

  # Do not eager load code on boot.
  config.eager_load = false

  # Show full error reports.
  config.consider_all_requests_local = true

  # Enable server timing.
  config.server_timing = true

  # Enable/disable Action Controller caching. By default Action Controller caching is disabled.
  # Run rails dev:cache to toggle Action Controller caching.
  if Rails.root.join("tmp/caching-dev.txt").exist?
    config.action_controller.perform_caching = true
    config.action_controller.enable_fragment_cache_logging = true
    config.public_file_server.headers = { "cache-control" => "public, max-age=#{2.days.to_i}" }
  else
    config.action_controller.perform_caching = false
  end

  # Change to :null_store to avoid any caching.
  config.cache_store = :memory_store

  # Store uploaded files on the local file system (see config/storage.yml for options).
  config.active_storage.service = :local

  # Don't care if the mailer can't send.
  config.action_mailer.raise_delivery_errors = false

  # Make template changes take effect immediately.
  config.action_mailer.perform_caching = false

  # The host for links built outside a request: mailers, meeting links,
  # calendar feed URLs. Set APPLICATION_HOST (and APPLICATION_PROTOCOL=https)
  # to share links through a tunnel, so they do not point at localhost.
  link_options = if config.x.application_host
    { host: config.x.application_host, protocol: ENV.fetch("APPLICATION_PROTOCOL", "https") }
  else
    { host: "localhost", port: 3000 }
  end
  config.action_mailer.default_url_options     = link_options
  config.action_controller.default_url_options = link_options
  config.hosts << config.x.application_host if config.x.application_host

  config.action_mailer.delivery_method = :letter_opener

  # Print deprecation notices to the Rails logger.
  config.active_support.deprecation = :log

  # Raise an error on page load if there are pending migrations.
  config.active_record.migration_error = :page_load

  # Highlight code that triggered database queries in logs.
  config.active_record.verbose_query_logs = true

  # Append comments with runtime information tags to SQL queries in logs.
  config.active_record.query_log_tags_enabled = true

  # Highlight code that enqueued background job in logs.
  config.active_job.verbose_enqueue_logs = true

  # Highlight code that triggered redirect in logs.
  config.action_dispatch.verbose_redirect_logs = true

  # Suppress logger output for asset requests.
  config.assets.quiet = true

  # Annotate rendered view with file names.
  config.action_view.annotate_rendered_view_with_filenames = true

  # Raise error when a before_action's only/except options reference missing actions.
  config.action_controller.raise_on_missing_callback_actions = true

  config.hosts << "heron-selected-literally.ngrok-free.app"

  # Fixed, non-secret keys so a new checkout can save OAuth tokens with no
  # setup. An env var or a development credentials key still wins, so data
  # that a developer encrypted with their own key still reads.
  {
    primary_key: "development-primary-key-not-a-secret",
    deterministic_key: "development-deterministic-key-not-a-secret",
    key_derivation_salt: "development-key-derivation-salt-not-a-secret"
  }.each do |key, value|
    next if Rails.application.credentials.dig(:active_record_encryption, key).present?

    config.active_record.encryption[key] ||= value
  end
end
