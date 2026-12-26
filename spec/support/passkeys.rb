# frozen_string_literal: true

require "webauthn/fake_client"

module PasskeyHelpers
  # Runs the registration ceremony of the API and returns the stored passkey.
  def register_passkey(user, client, nickname: nil)
    headers = auth_headers_for(user)
    post "/api/user/passkeys/registration_options", headers: headers
    options    = JSON.parse(response.body)
    credential = client.create(challenge: options.dig("options", "challenge"))
    post "/api/user/passkeys", params:  { handle: options["handle"], nickname: nickname, credential: credential },
                               headers: headers, as: :json
    Passkey.find_by(external_id: credential["id"])
  end
end

RSpec.configure do |config|
  config.include PasskeyHelpers, type: :request
end
