# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Dashboard::DisplayTokens", type: :request do
  let(:user) { create(:user) }

  before { sign_in user }

  after { Flipper.disable(FeatureFlags::DISPLAY_FEED) }

  it "answers 404 while the flag is off" do
    get dashboard_display_tokens_path
    expect(response).to have_http_status(:not_found)

    post dashboard_display_tokens_path, params: { display_token: { name: "Desk" } }
    expect(response).to have_http_status(:not_found)
    expect(DisplayToken.count).to eq(0)
  end

  it "shows no link on the settings page while the flag is off" do
    get dashboard_settings_path

    expect(response.body).not_to include(dashboard_display_tokens_path)
  end

  context "when the flag is on for the person" do
    before { Flipper.enable_actor(FeatureFlags::DISPLAY_FEED, user) }

    it "links to the page from the settings page" do
      get dashboard_settings_path

      expect(response.body).to include(dashboard_display_tokens_path)
    end

    it "makes a token and shows it on the next page view only" do
      post dashboard_display_tokens_path, params: { display_token: { name: "Dorm desk" } }

      display_token = DisplayToken.sole
      expect(display_token).to have_attributes(user: user, name: "Dorm desk")
      expect(response).to redirect_to(dashboard_display_tokens_path)

      follow_redirect!
      raw = response.body[/witd_[\w-]+/]
      expect(DisplayToken.authenticate(raw)).to eq(display_token)
      expect(response.body).to include("Dorm desk", display_token.last4)

      get dashboard_display_tokens_path
      expect(response.body).not_to include(raw)
    end

    it "refuses a token with no name" do
      post dashboard_display_tokens_path, params: { display_token: { name: " " } }

      expect(DisplayToken.count).to eq(0)
      expect(flash[:alert]).to eq("Name can't be blank")
    end

    it "revokes the person's own token" do
      display_token = create(:display_token, user: user)

      delete dashboard_display_token_path(display_token.public_id)

      expect(display_token.reload).to be_revoked
      expect(flash[:notice]).to eq("Token revoked. The display stops getting your schedule at its next update.")
    end

    it "does not revoke another person's token" do
      other = create(:display_token)

      delete dashboard_display_token_path(other.public_id)

      expect(other.reload).not_to be_revoked
      expect(flash[:alert]).to eq("Token not found.")
    end
  end
end
