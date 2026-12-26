# frozen_string_literal: true

require "rails_helper"

RSpec.describe Faculties::RateMyProfessorClient, type: :service do
  subject(:service) { described_class.new }

  let(:base_url) { Faculties::RateMyProfessorClient::BASE_URL }

  def stub_graphql(operation_name, status: 200, body: nil, fixture: nil)
    response_body = body || file_fixture("rate_my_professor/#{fixture}").read

    stub_request(:post, base_url)
      .with(body: hash_including("operationName" => operation_name))
      .to_return(status: status, body: response_body, headers: { "Content-Type" => "application/json" })
  end

  it "sets timeouts, so a slow RateMyProfessors does not hold a thread" do
    allow(Faraday).to receive(:new).and_call_original
    stub_graphql("NewSearchTeachersQuery", fixture: "search_results.json")

    service.search_professors("Ada Byron")

    expect(Faraday).to have_received(:new)
      .with(hash_including(url: base_url, request: { open_timeout: 5, timeout: 15 }))
  end

  describe "#search_professors" do
    it "sends the search text and school in the GraphQL variables" do
      stub_graphql("NewSearchTeachersQuery", fixture: "search_results.json")

      service.search_professors("Ada Byron", school_id: "custom-school", count: 5)

      expect(WebMock).to have_requested(:post, base_url).with { |req|
        payload = JSON.parse(req.body)
        payload["variables"]["query"]["text"] == "Ada Byron" &&
          payload["variables"]["query"]["schoolID"] == "custom-school" &&
          payload["variables"]["count"] == 5
      }
    end

    it "raises when the request times out" do
      stub_request(:post, base_url)
        .with(body: hash_including("operationName" => "NewSearchTeachersQuery"))
        .to_timeout

      expect { service.search_professors("Ada Byron") }.to raise_error(Faraday::ConnectionFailed)
    end
  end

  context "with a real cache store" do
    before { allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::MemoryStore.new) }

    it "sends the request again and overwrites the cache when force is true" do
      stub_graphql("TeacherRatingsPageQuery", body: { data: { node: { firstName: "Old" } } }.to_json)
      service.get_teacher_details("VGVhY2hlci0xMjM0NTY=")
      stub_graphql("TeacherRatingsPageQuery", fixture: "teacher_details.json")

      service.get_teacher_details("VGVhY2hlci0xMjM0NTY=", force: true)
      cached = service.get_teacher_details("VGVhY2hlci0xMjM0NTY=")

      expect(cached.dig("data", "node", "firstName")).to eq("Ada")
      expect(WebMock).to have_requested(:post, base_url).twice
    end

    it "fetches every ratings page again when force is true" do
      stub_graphql("RatingsListQuery", fixture: "ratings_empty.json")
      service.get_all_ratings("VGVhY2hlci0xMjM0NTY=")

      service.get_all_ratings("VGVhY2hlci0xMjM0NTY=", force: true)

      expect(WebMock).to have_requested(:post, base_url).twice
    end
  end

  describe "#get_all_ratings" do
    it "walks every page and concatenates the rating nodes" do
      stub_request(:post, base_url)
        .with(body: hash_including("operationName" => "RatingsListQuery", "variables" => hash_including("cursor" => nil)))
        .to_return(status: 200, body: file_fixture("rate_my_professor/ratings_page1.json").read,
                   headers: { "Content-Type" => "application/json" })

      stub_request(:post, base_url)
        .with(body: hash_including("operationName" => "RatingsListQuery", "variables" => hash_including("cursor" => "cursor-1")))
        .to_return(status: 200, body: file_fixture("rate_my_professor/ratings_page2.json").read,
                   headers: { "Content-Type" => "application/json" })

      all_ratings = service.get_all_ratings("VGVhY2hlci0xMjM0NTY=")

      expect(all_ratings.map { |r| r["legacyId"] }).to eq([ 1, 2 ])
    end

    it "stops without raising when the node is missing from the response" do
      stub_graphql("RatingsListQuery", body: { data: { node: nil } }.to_json)

      expect(service.get_all_ratings("unknown-id")).to eq([])
    end
  end

  describe "#faculty_directory_url" do
    it "builds a WIT faculty directory search link from a name" do
      url = service.faculty_directory_url(first_name: "Ada", last_name: "Byron")

      expect(url).to eq(
        "https://wit.edu/faculty-staff-directory?search=Ada+Byron&dept=&school=&employee_type=All"
      )
    end

    it "URL-encodes names with special characters" do
      url = service.faculty_directory_url(first_name: "Jean-Luc", last_name: "O'Reilly")

      expect(url).to include(URI.encode_www_form_component("Jean-Luc"))
      expect(url).to include(URI.encode_www_form_component("O'Reilly"))
    end
  end

  describe "failed responses" do
    before { allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::MemoryStore.new) }

    def stub_failure(operation_name, status:, fixture:, content_type:)
      stub_request(:post, base_url)
        .with(body: hash_including("operationName" => operation_name))
        .to_return(status: status, body: file_fixture("rate_my_professor/#{fixture}").read,
                   headers: { "Content-Type" => content_type })
    end

    it "raises on a 429 JSON body and does not cache it" do
      stub_failure("NewSearchTeachersQuery", status: 429, fixture: "rate_limited.json", content_type: "application/json")

      2.times do
        expect { service.search_professors("Ada Byron") }
          .to raise_error(Faculties::RateMyProfessorClient::Error, /429/)
      end

      expect(WebMock).to have_requested(:post, base_url).twice
    end

    it "raises on a 503 HTML body and does not cache it" do
      stub_failure("TeacherRatingsPageQuery", status: 503, fixture: "unavailable.html", content_type: "text/html")

      2.times do
        expect { service.get_teacher_details("VGVhY2hlci0xMjM0NTY=") }
          .to raise_error(Faculties::RateMyProfessorClient::Error, /503/)
      end

      expect(WebMock).to have_requested(:post, base_url).twice
    end

    it "raises on a 200 response whose body is not a JSON object" do
      stub_failure("RatingsListQuery", status: 200, fixture: "unavailable.html", content_type: "text/html")

      expect { service.get_ratings("VGVhY2hlci0xMjM0NTY=") }
        .to raise_error(Faculties::RateMyProfessorClient::Error, /body/)
    end

    it "stops without raising when a ratings page has no pageInfo" do
      stub_graphql("RatingsListQuery", body: { data: { node: { ratings: { edges: [ { node: { legacyId: 7 } } ] } } } }.to_json)

      expect(service.get_all_ratings("VGVhY2hlci0xMjM0NTY=").map { |r| r["legacyId"] }).to eq([ 7 ])
    end
  end
end
