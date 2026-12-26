# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Signing in to the dashboard with Google", type: :request do
  let(:email) { "webui@wit.edu" }

  before { mock_google_sign_in(uid: "google-uid-123", email: email) }

  it "keeps the person signed in after the idle timeout" do
    get "/auth/google_oauth2/callback"

    travel(User.timeout_in + 1.minute) do
      get dashboard_settings_path
      expect(response).to have_http_status(:ok)
    end
  end

  it "asks the person to sign in again once the remember period ends" do
    get "/auth/google_oauth2/callback"

    travel(User.remember_for + 1.day) do
      # A timed-out GET is sent back to the page it asked for, signed out.
      get dashboard_root_path
      follow_redirect! while response.redirect? && URI(response.location).path != new_user_session_path

      expect(response).to be_redirect
      expect(URI(response.location).path).to eq(new_user_session_path)
    end
  end
  context "when calendar scopes are granted and the Google account is on another user" do
    before { mock_google_sign_in(uid: "google-uid-123", email: email, granted_scopes: "email profile calendar") }

    it "signs the person in and keeps the other user's credential" do
      other = create(:oauth_credential, uid: "google-uid-123")

      get "/auth/google_oauth2/callback"

      expect(response).to redirect_to(dashboard_root_path)
      expect(flash[:alert]).to include("connected to another user")
      expect(other.reload.access_token).to eq("factory-access-token")
      expect(User.find_by(email: email).oauth_credentials).to be_empty
    end
  end
end
