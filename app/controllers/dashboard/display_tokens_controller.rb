# frozen_string_literal: true

module Dashboard
  # The owner's page for display tokens (docs/display-feed.md): make a token
  # for an e-paper display such as TRMNL, see the tokens, and revoke one.
  class DisplayTokensController < Dashboard::ApplicationController
    # The new token, kept for one page view. The flash would show it in a
    # banner that closes after five seconds.
    NEW_TOKEN_KEY = :new_display_token

    # An account page. It works before the user processes any courses.
    skip_before_action :require_processed_courses
    require_feature FeatureFlags::DISPLAY_FEED, "Display tokens are not enabled"
    after_action :verify_policy_scoped, only: :index

    def index
      authorize DisplayToken, :index?

      @display_tokens = policy_scope(DisplayToken).newest_first
      @new_token      = session.delete(NEW_TOKEN_KEY)
      @display_token  = DisplayToken.new
    end

    def create
      authorize DisplayToken, :create?

      display_token = current_user.display_tokens.new(name: params.expect(display_token: [ :name ])[:name].to_s.strip)
      if display_token.save
        session[NEW_TOKEN_KEY] = display_token.token
        redirect_to dashboard_display_tokens_path, notice: "Token made. Copy it now: it is shown only once."
      else
        redirect_to dashboard_display_tokens_path, alert: display_token.errors.full_messages.to_sentence
      end
    end

    def destroy
      # The scope is the access check: another person's token finds nothing.
      display_token = policy_scope(DisplayToken).find_by_public_id(params[:id])
      unless display_token
        skip_authorization
        return redirect_to(dashboard_display_tokens_path, alert: "Token not found.")
      end

      authorize display_token, :destroy?

      display_token.revoke!
      redirect_to dashboard_display_tokens_path,
                  notice: "Token revoked. The display stops getting your schedule at its next update."
    end
  end
end
