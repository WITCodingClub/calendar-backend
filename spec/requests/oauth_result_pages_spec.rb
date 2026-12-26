# frozen_string_literal: true

require "rails_helper"

RSpec.describe "OAuth result pages", type: :request do
  # The error comes from the URL, so anyone can write it.
  it "shows the error of a failed connection as text, not as HTML" do
    get "/oauth/failure", params: { error: "<script>alert(1)</script>" }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("&lt;script&gt;alert(1)&lt;/script&gt;")
    expect(response.body).not_to include("<script>alert(1)</script>")
  end
end
