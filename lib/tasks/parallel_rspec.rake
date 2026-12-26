# frozen_string_literal: true

namespace :db do
  namespace :test do
    # Used by bin/parallel-rspec. A clone takes about 0.1 seconds. Loading
    # db/schema.rb again for each worker takes about 2 seconds of Rails boot.
    desc "Clone the test database once for each parallel spec worker"
    task :clone_for_workers, [ :count ] => :load_config do |_task, args|
      abort "db:test:clone_for_workers runs only with RAILS_ENV=test" unless Rails.env.test?

      template = ActiveRecord::Base.configurations.configs_for(env_name: "test", name: "primary")
      # A database with an open connection cannot be a template.
      ActiveRecord::Base.connection_handler.clear_all_connections!
      ActiveRecord::Base.establish_connection(template.configuration_hash.merge(database: "postgres"))
      connection = ActiveRecord::Base.lease_connection

      (1..Integer(args.fetch(:count))).each do |number|
        clone = connection.quote_table_name("#{template.database}_#{number}")
        # FORCE ends connections of a worker that a stopped run left behind.
        connection.execute("DROP DATABASE IF EXISTS #{clone} WITH (FORCE)")
        connection.execute("CREATE DATABASE #{clone} TEMPLATE #{connection.quote_table_name(template.database)}")
      end
    end
  end
end
