# frozen_string_literal: true

# The admin layout requests the latest GitHub release on every render.
RSpec.configure do |config|
  config.before(:each, file_path: %r{spec/requests/admin/}) do
    stub_request(:get, "https://api.github.com/repos/WITCodingClub/calendar/releases/latest")
      .to_return(status: 200, body: { tag_name: "v0.0.0" }.to_json)
  end
end
