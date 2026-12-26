# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Google RISC webhook", type: :request do
  let(:token) { "synthetic-header.synthetic_claims.synthetic-signature" }

  def deliver(body, content_type: "application/secevent+jwt")
    post "/risc/events", params: body, headers: { "CONTENT_TYPE" => content_type }
  end

  it "queues the token, sent as the body or in a JSON object" do
    [ token, "#{token}\n", { token: token }.to_json, { jwt: token }.to_json ].each do |body|
      expect { deliver(body) }.to have_enqueued_job(Risc::ProcessEventJob).with(token)
      expect(response).to have_http_status(:accepted)
    end
  end

  it "answers 400 when the body holds no token" do
    [ "", "not a token", "\xFF.\xFF.\xFF", "[]", "5", "{}", { token: { a: 1 } }.to_json ].each do |body|
      expect { deliver(body) }.not_to have_enqueued_job(Risc::ProcessEventJob)
      expect(response).to have_http_status(:bad_request)
    end
  end

  it "answers 503 when the queue does not take the job, so that Google can send the event again" do
    # Active Job raises the first error and keeps the second one on the job.
    [ ActiveRecord::ConnectionNotEstablished, ActiveJob::EnqueueError ].each do |error|
      allow(ActiveJob::Base.queue_adapter).to receive(:enqueue).and_raise(error)

      allow(Rails.error).to receive(:report)
      deliver(token)

      expect(Rails.error).to have_received(:report).with(an_instance_of(error), handled: true)
      expect(response).to have_http_status(:service_unavailable)
    end
  end
end
