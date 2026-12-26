# frozen_string_literal: true

# HttpFetcher and the Google API client (through Retriable) retry a busy server
# or a dropped connection, and wait between the tries. Examples count the tries
# but do not wait.
Retriable.configure { |config| config.sleep_disabled = true }

RSpec.configure do |config|
  config.before do
    allow_any_instance_of(Faraday::Retry::Middleware).to receive(:sleep) # rubocop:disable RSpec/AnyInstance
  end
end
