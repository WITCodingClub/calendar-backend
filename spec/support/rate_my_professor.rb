# frozen_string_literal: true

# Stubs of the RateMyProfessors GraphQL API, at the HTTP boundary.
module RateMyProfessorStubs
  def stub_rmp_graphql(operation_name, status: 200, body: nil, fixture: nil)
    stub_request(:post, Faculties::RateMyProfessorClient::BASE_URL)
      .with(body: hash_including("operationName" => operation_name))
      .to_return(status: status, body: body || file_fixture("rate_my_professor/#{fixture}").read,
                 headers: { "Content-Type" => "application/json" })
  end

  # The two ratings pages, in the order that the cursor asks for them.
  def stub_rmp_rating_pages
    { nil => "ratings_page1.json", "cursor-1" => "ratings_page2.json" }.each do |cursor, fixture|
      stub_request(:post, Faculties::RateMyProfessorClient::BASE_URL)
        .with(body: hash_including("operationName" => "RatingsListQuery", "variables" => hash_including("cursor" => cursor)))
        .to_return(status: 200, body: file_fixture("rate_my_professor/#{fixture}").read,
                   headers: { "Content-Type" => "application/json" })
    end
  end
end

RSpec.configure do |config|
  config.include RateMyProfessorStubs
end
