# frozen_string_literal: true

# The Google answer that OmniAuth gives in "Sign in with Google" specs. All
# values are synthetic.
module GoogleSignInHelpers
  def mock_google_sign_in(uid:, email:, granted_scopes: "email profile", **credentials)
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider:    "google_oauth2",
      uid:         uid,
      info:        { email: email, first_name: "Test", last_name: "Student" },
      credentials: { token: "synthetic-access-token", expires_at: 1.hour.from_now.to_i, **credentials },
      extra:       { raw_info: { granted_scopes: granted_scopes } }
    )
  end
end

RSpec.configure do |config|
  config.include GoogleSignInHelpers, type: :request

  config.after(:each, type: :request) do
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end
end
