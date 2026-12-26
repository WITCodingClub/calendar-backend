# frozen_string_literal: true

require "rails_helper"

RSpec.describe "oauth rake tasks" do
  let(:user) { create(:user) }
  let!(:google) { create(:oauth_credential, user: user, email: user.email) }
  let!(:microsoft) { create(:oauth_credential, user: user, email: user.email.upcase, provider: "microsoft") }

  it "oauth:revoke revokes every credential with the email" do
    allow(OauthCredentials::RevokeJob).to receive(:perform_now)

    expect { run_task("oauth:revoke", user.email) }.to output(/google.*microsoft/m).to_stdout

    expect(OauthCredentials::RevokeJob).to have_received(:perform_now).with(google.id)
    expect(OauthCredentials::RevokeJob).to have_received(:perform_now).with(microsoft.id)
  end

  it "oauth:revoke tries the next credential when one fails, and exits with an error" do
    allow(OauthCredentials::RevokeJob).to receive(:perform_now)
    allow(OauthCredentials::RevokeJob).to receive(:perform_now).with(google.id).and_raise(StandardError, "synthetic failure")

    expect { expect { run_task("oauth:revoke", user.email) }.to raise_error(SystemExit) }.to output(/Could not revoke credential #{google.id}/).to_stdout

    expect(OauthCredentials::RevokeJob).to have_received(:perform_now).with(microsoft.id)
  end

  it "oauth:check shows every credential with the email" do
    expect { run_task("oauth:check", user.email) }.to output(/Provider: google.*Provider: microsoft/m).to_stdout
  end
end
