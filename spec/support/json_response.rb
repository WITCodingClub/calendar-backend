# frozen_string_literal: true

module JsonResponse
  def json = response.parsed_body
end

RSpec.configure do |config|
  config.include JsonResponse, type: :request
end
