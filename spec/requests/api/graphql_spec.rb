# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Api::Graphql", type: :request do
  include_context "catalog fixtures"

  def json = JSON.parse(response.body)

  # Real clients POST JSON, so booleans and numbers keep their types. A
  # form-encoded post would turn every variable into a string.
  def gql(query, variables: nil)
    post "/api/v1/graphql", params: { query: query, variables: variables }, as: :json
    json
  end

  describe "sections" do
    let(:query) do
      <<~GQL
        query($filter: SectionFilterInput) {
          sections(filter: $filter, first: 50) {
            totalCount
            nodes { crn courseCode title creditHours status }
          }
        }
      GQL
    end

    it "returns active sections with a total count" do
      result = gql(query)

      expect(response).to have_http_status(:ok)
      expect(result["errors"]).to be_nil
      expect(result["data"]["sections"]["totalCount"]).to eq(4)
      expect(result["data"]["sections"]["nodes"].map { |n| n["crn"] })
        .to eq([ 10_001, 10_002, 10_003, 20_001 ])
    end

    it "exposes the sections Banner pairs together" do
      comp2000.update!(link_identifier: "A1", is_section_linked: true)
      comp2000b.update!(link_identifier: "B1", is_section_linked: true)

      result = gql(<<~GQL, variables: { filter: { crns: [ 10_002 ] } })
        query($filter: SectionFilterInput) {
          sections(filter: $filter, first: 1) {
            nodes { crn linked { required identifier crns pubIds } }
          }
        }
      GQL

      expect(result["errors"]).to be_nil
      expect(result["data"]["sections"]["nodes"].first["linked"]).to eq(
        "required" => true, "identifier" => "A1", "crns" => [ 10_003 ],
        "pubIds" => [ comp2000b.public_id ]
      )
    end

    it "filters by the public id it publishes" do
      result = gql(<<~GQL, variables: { filter: { pubIds: [ comp2000.public_id ] } })
        query($filter: SectionFilterInput) {
          sections(filter: $filter, first: 5) { nodes { crn } }
        }
      GQL

      expect(result["errors"]).to be_nil
      expect(result["data"]["sections"]["nodes"].map { |n| n["crn"] }).to eq([ 10_002 ])
    end

    it "applies the same filters as the REST surface" do
      result = gql(query, variables: { filter: { subject: [ "COMP" ], meetsOn: [ "FRIDAY" ] } })

      expect(result["data"]["sections"]["nodes"].map { |n| n["crn"] }).to eq([ 10_001, 10_003 ])
    end

    it "agrees with REST on the count for the same filters" do
      result = gql(query, variables: { filter: { freeDays: [ "FRIDAY" ], beginsAfter: "10:00" } })
      get "/api/v1/catalog/sections", params: { free_days: "friday", begins_after: "10:00" }

      expect(result["data"]["sections"]["totalCount"]).to eq(json["meta"]["total_count"])
    end

    it "paginates with Relay cursors" do
      result = gql(<<~GQL)
        { sections(first: 2) {
            totalCount
            pageInfo { hasNextPage }
            nodes { crn }
        } }
      GQL

      expect(result["data"]["sections"]["totalCount"]).to eq(4)
      expect(result["data"]["sections"]["nodes"].size).to eq(2)
      expect(result["data"]["sections"]["pageInfo"]["hasNextPage"]).to be(true)
    end

    it "filters by open seats with openOnly and includeWaitlist" do
      comp1000.update!(seats_capacity: 30, seats_available: 5)
      comp2000.update!(seats_capacity: 30, seats_available: 0, waitlist_capacity: 10, waitlist_available: 2)

      open_only = gql(query, variables: { filter: { openOnly: true } })
      with_waitlist = gql(query, variables: { filter: { openOnly: true, includeWaitlist: true } })

      expect(open_only["data"]["sections"]["totalCount"]).to eq(1)
      expect(with_waitlist["data"]["sections"]["totalCount"]).to eq(2)
    end

    it "includes cancelled sections only when asked" do
      result = gql(query, variables: { filter: { includeCancelled: true } })

      expect(result["data"]["sections"]["totalCount"]).to eq(5)
    end
  end

  describe "nested section data" do
    it "resolves meeting times, location, instructors, and the final exam" do
      result = gql(<<~GQL)
        { section(crn: 10001) {
            crn
            subjectCode
            term { uid name }
            meetingTimes {
              day beginTime endTime durationMinutes
              location { display building { abbreviation } rooms { number floor } }
            }
            instructors { name rmp { avgRating numRatings wouldTakeAgainPercent } }
            finalExam { date location }
        } }
      GQL

      section = result["data"]["section"]
      expect(result["errors"]).to be_nil
      expect(section["subjectCode"]).to eq("COMP")
      expect(section["term"]).to eq("uid" => 202_710, "name" => "Fall 2026")
      expect(section["meetingTimes"].map { |m| m["day"] }).to eq(%w[MONDAY FRIDAY])
      expect(section["meetingTimes"].first["durationMinutes"]).to eq(75)
      expect(section["meetingTimes"].first["location"]["building"]["abbreviation"]).to eq("ANNX")
      expect(section["instructors"].first["rmp"]["avgRating"]).to eq(4.5)
      expect(section["finalExam"]).to eq("date" => "2026-12-17", "location" => "ANNX 306")
    end

    it "describes location the same way the REST surface does" do
      result = gql("{ section(crn: 10001) { meetingTimes { location { display } } } }")
      get "/api/v1/catalog/sections/10001"

      expect(result["data"]["section"]["meetingTimes"].first["location"]["display"])
        .to eq(json["data"]["meeting_times"].first["location"]["display"])
    end

    it "returns a null location when no room is assigned" do
      result = gql("{ section(crn: 10002) { meetingTimes { location { display } } } }")

      expect(result["data"]["section"]["meetingTimes"].first["location"]).to be_nil
    end

    it "returns a null display for a placeholder TBD building" do
      tbd  = create(:building, abbreviation: "TBD", name: "To Be Determined")
      room = create(:room, building: tbd, number: "TBD")
      comp2000.meeting_times.first.rooms << room

      result = gql("{ section(crn: 10002) { meetingTimes { location { display building { abbreviation } } } } }")

      location = result["data"]["section"]["meetingTimes"].first["location"]
      expect(result["errors"]).to be_nil
      expect(location["display"]).to be_nil
      expect(location["building"]["abbreviation"]).to eq("TBD")
    end

    it "returns null Rate My Professors data for an unrated instructor" do
      result = gql("{ section(crn: 10002) { instructors { name rmp { avgRating } } } }")

      expect(result["data"]["section"]["instructors"].first["rmp"]).to be_nil
    end

    it "returns null for an unknown CRN rather than erroring" do
      result = gql("{ section(crn: 44444) { crn } }")

      expect(result["errors"]).to be_nil
      expect(result["data"]["section"]).to be_nil
    end

    it "returns cancelled sections by CRN" do
      result = gql("{ section(crn: 10999) { status } }")

      expect(result["data"]["section"]["status"]).to eq("cancelled")
    end
  end

  describe "terms, subjects, and instructors" do
    it "returns terms newest first with section counts" do
      result = gql("{ terms { uid name season year sectionCount } }")

      expect(result["data"]["terms"].map { |t| t["uid"] }).to eq([ 202_710, 202_620 ])
      expect(result["data"]["terms"].first["sectionCount"]).to eq(3)
      expect(result["data"]["terms"].first["season"]).to eq("FALL")
    end

    it "returns one term by uid" do
      result = gql("{ term(uid: 202710) { name } }")

      expect(result["data"]["term"]["name"]).to eq("Fall 2026")
    end

    it "returns subjects with counts, narrowed by term" do
      result = gql("{ subjects(termUid: 202710) { subject code sectionCount } }")

      expect(result["data"]["subjects"])
        .to eq([ { "subject" => "Computer Science (COMP)", "code" => "COMP", "sectionCount" => 3 } ])
    end

    it "returns instructors, counted once each" do
      result = gql('{ instructors(q: "byron", first: 10) { totalCount nodes { name pubId } } }')

      expect(result["data"]["instructors"]["totalCount"]).to eq(1)
      expect(result["data"]["instructors"]["nodes"].first["name"]).to eq("Ada Byron")
    end
  end

  describe "reviews" do
    let!(:group_work) do
      create(:rmp_rating, faculty: ada, course_name: "COMP1050", clarity_rating: 5,
                          rating_tags: "Group projects--Caring", comment: "Lots of group projects.",
                          rating_date: 2.days.ago)
    end

    let!(:tough_exams) do
      create(:rmp_rating, faculty: ada, clarity_rating: 2, comment: "The exams are brutal.",
                          rating_date: 1.day.ago)
    end

    it "returns reviews with their instructor and their source" do
      result = gql('{ reviews(first: 10) { totalCount nodes { comment tags source instructor { name } } } }')

      expect(result["errors"]).to be_nil
      expect(result["data"]["reviews"]["totalCount"]).to eq(2)

      newest = result["data"]["reviews"]["nodes"].first
      expect(newest["comment"]).to eq("The exams are brutal.")
      expect(newest["source"]).to eq("ratemyprofessors.com")
      expect(newest["instructor"]["name"]).to eq("Ada Byron")
    end

    it "keeps one instructor's reviews" do
      create(:rmp_rating, faculty: grace, comment: "Someone else's class.")

      result = gql("{ reviews(instructor: \"#{ada.public_id}\", first: 10) { totalCount } }")

      expect(result["data"]["reviews"]["totalCount"]).to eq(2)
    end

    it "splits the tags Rate My Professors joins together" do
      result = gql('{ reviews(sentiment: "positive", first: 10) { nodes { tags } } }')

      expect(result["data"]["reviews"]["nodes"].first["tags"]).to eq([ "Group projects", "Caring" ])
    end

    it "ranks by meaning when asked", :semantic_search do
      give_embedding(group_work, 0.05)
      give_embedding(tough_exams, 0.95)
      stub_openai_embeddings([ embedding_vector(0.0) ])

      result = gql('{ reviews(q: "team assignments", semantic: true, first: 10) { nodes { comment } } }')

      expect(result["data"]["reviews"]["nodes"].map { |r| r["comment"] })
        .to eq([ "Lots of group projects.", "The exams are brutal." ])
    end
  end

  describe "similar" do
    it "returns the sections closest to one section" do
      give_embedding(comp1000, 0.00)
      give_embedding(comp2000, 0.10)
      give_embedding(math1750, 0.90)

      result = gql("{ section(crn: 10001) { similar(limit: 5) { crn } } }")

      expect(result["errors"]).to be_nil
      expect(result["data"]["section"]["similar"].map { |s| s["crn"] }).to eq([ 10_002, 10_003 ])
    end

    it "returns the instructors closest to one instructor" do
      give_embedding(ada, 0.00)
      give_embedding(grace, 0.10)

      result = gql("{ instructors(q: \"byron\", first: 1) { nodes { similar { name } } } }")

      expect(result["data"]["instructors"]["nodes"].first["similar"].map { |i| i["name"] }).to eq([ "Grace Hop" ])
    end

    it "refuses similar inside similar, also through a fragment and another type" do
      nested = [
        "{ section(crn: 10001) { similar { similar { crn } } } }",
        "{ section(crn: 10001) { similar { instructors { similar { name } } } } }",
        "query { section(crn: 10001) { similar { ...more } } } fragment more on Section { again: similar { crn } }",
        "{ section(crn: 10001) { similar { course { unlocks { unlocks { code } } } } } }"
      ]

      nested.each do |query|
        result = gql(query)

        expect(result["data"]).to be_nil
        expect(result["errors"].first.dig("extensions", "code")).to eq("NESTED_LIST_LIMIT")
      end
    end

    it "allows similar on two separate paths" do
      result = gql("{ section(crn: 10001) { similar { crn } instructors { similar { name } } } }")

      expect(result["errors"]).to be_nil
    end

    it "is empty for a section with no vector" do
      result = gql("{ section(crn: 10001) { similar { crn } } }")

      expect(result["data"]["section"]["similar"]).to be_empty
    end
  end

  describe "semantic search", :semantic_search do
    before { stub_openai_embeddings([ embedding_vector(0.0) ]) }

    it "ranks sections by meaning" do
      give_embedding(comp1000, 0.05)
      give_embedding(math1750, 0.95)

      result = gql('{ sections(filter: { q: "learn to program", semantic: true }, first: 10) { nodes { crn } } }')

      expect(result["errors"]).to be_nil
      expect(result["data"]["sections"]["nodes"].map { |n| n["crn"] }).to eq([ 10_001, 20_001 ])
    end

    it "ranks instructors by meaning" do
      give_embedding(ada, 0.05)
      give_embedding(grace, 0.95)

      result = gql('{ instructors(q: "teaches computing", semantic: true, first: 10) { nodes { name } } }')

      expect(result["data"]["instructors"]["nodes"].map { |n| n["name"] }).to eq([ "Ada Byron", "Grace Hop" ])
    end

    it "falls back to the literal match when semantic is not asked for" do
      result = gql('{ instructors(q: "byron", first: 10) { nodes { name } } }')

      expect(result["data"]["instructors"]["nodes"].map { |n| n["name"] }).to eq([ "Ada Byron" ])
      expect(a_request(:post, Embeddings::Generator::API_URL)).not_to have_been_made
    end

    it "refuses a query that asks for more than one semantic search, before it embeds anything" do
      result = gql(<<~GQL)
        {
          a: instructors(q: "teaches computing", semantic: true, first: 1) { nodes { name } }
          b: reviews(q: "group projects", semantic: true, first: 1) { nodes { comment } }
          c: sections(filter: { q: "learn to program", semantic: true }, first: 1) { nodes { crn } }
        }
      GQL

      expect(result["data"]).to be_nil
      expect(result["errors"].first["extensions"]).to include("code" => "TOO_MANY_SEMANTIC_SEARCHES")
      expect(a_request(:post, Embeddings::Generator::API_URL)).not_to have_been_made
    end

    it "counts aliases inside a fragment" do
      result = gql(<<~GQL)
        { ...Search ...Search2 }
        fragment Search on Query { a: instructors(q: "one", semantic: true, first: 1) { nodes { name } } }
        fragment Search2 on Query { b: instructors(q: "two", semantic: true, first: 1) { nodes { name } } }
      GQL

      expect(result["errors"].first["extensions"]).to include("code" => "TOO_MANY_SEMANTIC_SEARCHES")
    end

    it "does not count semantic: true without words, because nothing is embedded" do
      result = gql(<<~GQL)
        {
          a: instructors(semantic: true, first: 1) { nodes { name } }
          b: instructors(q: "teaches computing", semantic: true, first: 1) { nodes { name } }
        }
      GQL

      expect(result["errors"]).to be_nil
    end

    context "when the IP address has used up the semantic search budget" do
      include ActiveSupport::Testing::TimeHelpers

      # The throttle counts in fixed windows. Frozen time keeps every request
      # of an example in one window, so the budget cannot reset in the middle.
      around do |example|
        original = Rack::Attack.cache.store
        Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new
        freeze_time { example.run }
      ensure
        Rack::Attack.cache.store = original
      end

      it "answers 429 with Retry-After and the RateLimit fields, and embeds nothing" do
        limit = Rack::Attack.throttles.fetch("catalog/semantic").limit
        limit.times { get "/api/v1/catalog/instructors", params: { q: "teaches computing", semantic: "true" } }
        WebMock.reset_executed_requests!

        result = gql('{ instructors(q: "something new", semantic: true, first: 1) { nodes { name } } }')

        expect(response).to have_http_status(:too_many_requests)
        expect(response.headers["Retry-After"].to_i).to be_between(1, 60)
        expect(response.headers["ratelimit-policy"]).to include("\"catalog/semantic\"")
        expect(result["errors"].first["extensions"]).to include("code" => "RATE_LIMITED")
        expect(a_request(:post, Embeddings::Generator::API_URL)).not_to have_been_made
      end

      it "still serves a query with no semantic search" do
        limit = Rack::Attack.throttles.fetch("catalog/semantic").limit
        limit.times { get "/api/v1/catalog/instructors", params: { q: "teaches computing", semantic: "true" } }

        result = gql('{ instructors(q: "byron", first: 1) { nodes { name } } }')

        expect(response).to have_http_status(:ok)
        expect(result["errors"]).to be_nil
        expect(result.dig("data", "instructors", "nodes")).to be_an(Array)
      end
    end
  end

  describe "errors" do
    it "reports a runtime filter error as a GraphQL error" do
      result = gql('{ sections(filter: { beginsAfter: "half past nine" }) { totalCount } }')

      expect(result["errors"].first["message"]).to match(/Invalid time/)
    end

    it "returns 400 for malformed variables JSON" do
      post "/api/v1/graphql", params: { query: "{ terms { uid } }", variables: "{not json" }

      expect(response).to have_http_status(:bad_request)
      expect(json["errors"].first["message"]).to match(/Invalid variables JSON/)
    end

    # docs/public-catalog-api.md publishes maxDepth 12 and maxCost 500, so
    # these queries go past the real limits, not stubbed ones.
    it "rejects a query that nests deeper than the depth limit" do
      deep = "{ __type(name: \"Course\") { #{'ofType { ' * 11}name#{' }' * 11} } }"

      result = gql(deep)

      expect(result["data"]).to be_nil
      expect(result["errors"].pluck("message").join).to include("depth")
    end

    it "serves a query at the depth limit" do
      deep = "{ __type(name: \"Course\") { #{'ofType { ' * 10}name#{' }' * 10} } }"

      expect(gql(deep)["errors"]).to be_nil
    end

    it "rejects a query that costs more than the cost limit" do
      costly = "{ sections(first: 200) { nodes { crn title meetingTimes { day } } } }"

      result = gql(costly)

      expect(result["data"]).to be_nil
      expect(result["errors"].pluck("message").join).to include("complexity")
    end
  end

  describe "schema guarantees" do
    it "exposes no mutations" do
      expect(CatalogSchema.mutation).to be_nil
    end

    it "exposes no instructor contact fields" do
      fields = CatalogSchema.get_type("Instructor").fields.keys

      expect(fields).not_to include("email", "phone", "officeLocation")
    end

    # 200 is the public page limit in docs/public-catalog-api.md.
    it "caps page size so one query cannot pull the whole catalog" do
      expect(CatalogSchema.default_max_page_size).to eq(200)
    end
  end
end
