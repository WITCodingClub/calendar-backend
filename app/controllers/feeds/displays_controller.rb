# frozen_string_literal: true

module Feeds
  # GET /display/today: the class day of one person for an e-paper display,
  # such as TRMNL (docs/display-feed.md). The display polls this URL from its
  # own servers.
  #
  # The gate is a DisplayToken in the Authorization header. It is never read
  # from the URL, so it stays out of the access logs. With no token, the answer
  # is fixed demo data, so a TRMNL recipe shows a screen before its owner adds
  # a token. A token that is wrong or revoked gets 401.
  class DisplaysController < ActionController::API
    def show
      response.headers["Cache-Control"] = "private, no-store"

      token = request_token
      return render(json: Displays::Demo.payload) if token.nil?

      display_token = DisplayToken.authenticate(token)
      return render(json: { error: "Invalid display token", code: "UNAUTHORIZED" }, status: :unauthorized) unless display_token

      user = display_token.user
      return head(:not_found) unless Flipper.enabled?(FeatureFlags::DISPLAY_FEED, user)

      display_token.touch_last_used!
      render json: Displays::Today.new(user).payload
    end

    private

    # TRMNL sends "Bearer {{ token }}". With an empty field, the header can be
    # "Bearer " or, with the space trimmed, the word alone. Both mean no token.
    def request_token
      token = BearerToken.from(request.headers["Authorization"])
      token unless token.nil? || token.strip.casecmp?("Bearer")
    end
  end
end
