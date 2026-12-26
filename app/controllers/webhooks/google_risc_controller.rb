# frozen_string_literal: true

module Webhooks
  class GoogleRiscController < ApplicationController
    skip_before_action :verify_authenticity_token

    # Three base64url parts. The job checks the signature and the claims.
    TOKEN_FORMAT = /\A[\w-]+\.[\w-]+\.[\w-]+\z/

    def create
      token = extract_token_from_request
      return render json: { error: "Security event token missing" }, status: :bad_request if token.nil?

      # perform_later raises some enqueue errors and keeps the others on the job.
      Risc::ProcessEventJob.perform_later(token) { |job| raise job.enqueue_error if job.enqueue_error }
      head :accepted
    rescue => e
      # The token is not at fault. A 4xx would tell Google that it is, and the
      # event, which can name a hijacked account, would be lost.
      Rails.error.report(e, handled: true)
      head :service_unavailable
    end

    private

    # The token is the body, or a field of a JSON object.
    def extract_token_from_request
      request.body.rewind
      body = request.body.read

      token = begin
        parsed = JSON.parse(body)
        parsed.is_a?(Hash) ? parsed["token"] || parsed["jwt"] : nil
      rescue JSON::ParserError
        body
      end

      return unless token.is_a?(String)

      token = token.b.strip
      token.force_encoding(Encoding::UTF_8) if token.match?(TOKEN_FORMAT)
    end
  end
end
