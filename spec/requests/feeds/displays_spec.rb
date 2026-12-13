# frozen_string_literal: true

require "rails_helper"

RSpec.describe "GET /display/today" do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user) }
  let(:display_token) { create(:display_token, user: user) }
  let(:term) do
    create(:term, year: 2026, season: :fall, start_date: Date.new(2026, 9, 8), end_date: Date.new(2026, 12, 19))
  end
  let(:building) { create(:building, abbreviation: "FCTW", name: "Factory West Hall") }

  # Monday 2026-12-07: COMP 1001 at 9:00 and COMP 2002 at 13:00.
  # Tuesday 2026-12-08: MATH 3003 at 8:00.
  let!(:morning) { enroll("COMP", 1001, "Data Structures", :monday, 900, 1015, room: "212") }
  let!(:afternoon) { enroll("COMP", 2002, "Computer Networks", :monday, 1300, 1415, room: "305") }
  let!(:tuesday) { enroll("MATH", 3003, "Linear Algebra", :tuesday, 800, 915, room: "101") }

  after { Flipper.disable(FeatureFlags::DISPLAY_FEED) }

  def enroll(subject, number, title, day, begin_time, end_time, room:)
    course = create(:course, term: term, subject: subject, course_number: number, title: title)
    meeting_time = create(:course_meeting_time, course: course, day_of_week: day,
                                                begin_time: begin_time, end_time: end_time)
    create(:course_meeting_time_room, meeting_time: meeting_time, room: create(:room, building: building, number: room))
    create(:enrollment, user: user, course: course)
    course
  end

  def get_display(token = display_token.token)
    headers = token.nil? ? {} : { "Authorization" => "Bearer #{token}" }
    get "/display/today", headers: headers
  end

  def at(*args, &)
    travel_to(Time.zone.local(*args), &)
  end

  describe "the token" do
    before { Flipper.enable_actor(FeatureFlags::DISPLAY_FEED, user) }

    it "answers 401 for a token that is not known" do
      get_display("witd_not-a-real-token")

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body).to eq("error" => "Invalid display token", "code" => "UNAUTHORIZED")
    end

    it "answers 401 for a revoked token" do
      raw = display_token.token
      display_token.revoke!

      get_display(raw)

      expect(response).to have_http_status(:unauthorized)
    end

    it "does not accept the token in the query string" do
      get "/display/today", params: { token: display_token.token }

      expect(response.parsed_body["demo"]).to be(true)
    end

    it "answers with no cache and records the last use" do
      at(2026, 12, 7, 9, 30) { get_display }

      expect(response).to have_http_status(:ok)
      expect(response.headers["Cache-Control"]).to include("no-store")
      expect(display_token.reload.last_used_at).to eq(Time.zone.local(2026, 12, 7, 9, 30))
    end
  end

  describe "the demo payload" do
    it "answers demo data with no token, for a recipe that is not set up yet" do
      at(2026, 12, 7, 9, 30) { get_display(nil) }

      expect(response).to have_http_status(:ok)
      body = response.parsed_body
      expect(body["demo"]).to be(true)
      expect(body["mode"]).to eq("now_next")
      expect(body.dig("now", "course")).to be_present
    end

    it "answers demo data for an empty bearer token" do
      get_display("")

      expect(response.parsed_body["demo"]).to be(true)
    end

    # TRMNL sends "Bearer {{ token }}". With an empty field and the space
    # trimmed, only the word is left.
    it "answers demo data for the word Bearer alone" do
      get "/display/today", headers: { "Authorization" => "Bearer" }

      expect(response.parsed_body["demo"]).to be(true)
    end
  end

  it "answers 404 while the flag is off for the owner" do
    get_display

    expect(response).to have_http_status(:not_found)
  end

  describe "the modes" do
    before { Flipper.enable_actor(FeatureFlags::DISPLAY_FEED, user) }

    it "shows the class now and the next class during the day" do
      at(2026, 12, 7, 9, 30) { get_display }

      body = response.parsed_body
      expect(body).to include("version" => 1, "demo" => false, "mode" => "now_next",
                              "date_label" => "Monday, Dec 7", "updated_label" => "9:30 AM")
      expect(body["now"]).to include("course" => "COMP 1001", "title" => "Data Structures", "type" => "Lecture",
                                     "start" => "9:00 AM", "end" => "10:15 AM", "location" => "FCTW 212")
      expect(body["next"]).to include("course" => "COMP 2002", "start" => "1:00 PM", "starts_in_label" => "in 3 hr 30 min")
      expect(body["today"].pluck("course", "status")).to eq([ %w[COMP\ 1001 now], %w[COMP\ 2002 next] ])
    end

    it "shows the first class as next before the day starts" do
      at(2026, 12, 7, 8, 35) { get_display }

      body = response.parsed_body
      expect(body["mode"]).to eq("now_next")
      expect(body["now"]).to be_nil
      expect(body["next"]).to include("course" => "COMP 1001", "starts_in_label" => "in 25 min")
    end

    it "marks a class that ended as done between classes" do
      at(2026, 12, 7, 11, 0) { get_display }

      body = response.parsed_body
      expect(body["now"]).to be_nil
      expect(body["today"].pluck("status")).to eq(%w[done next])
    end

    it "shows tomorrow after the last class of the day ends" do
      at(2026, 12, 7, 14, 15) { get_display }

      body = response.parsed_body
      expect(body["mode"]).to eq("tomorrow")
      expect(body["tomorrow"]).to include("date_label" => "Tuesday, Dec 8", "count" => 1, "no_class_reason" => nil)
      expect(body.dig("tomorrow", "first")).to include("course" => "MATH 3003", "start" => "8:00 AM")
    end

    it "shows no_class on a day with no meetings" do
      at(2026, 12, 12, 10, 0) { get_display }

      body = response.parsed_body
      expect(body["mode"]).to eq("no_class")
      expect(body["today"]).to eq([])
      expect(body["no_class_reason"]).to be_nil
    end

    it "shows no_class with the reason on a holiday" do
      create(:university_calendar_event, category: "holiday", summary: "Reading Day", all_day: true,
                                         start_time: Time.zone.local(2026, 12, 7), end_time: Time.zone.local(2026, 12, 7, 23, 59))

      at(2026, 12, 7, 9, 30) { get_display }

      body = response.parsed_body
      expect(body["mode"]).to eq("no_class")
      expect(body["today"]).to eq([])
      expect(body["no_class_reason"]).to eq("Reading Day")
    end

    it "gives tomorrow's no-class reason when tomorrow is a holiday" do
      create(:university_calendar_event, category: "holiday", summary: "Snow Day", all_day: true,
                                         start_time: Time.zone.local(2026, 12, 8), end_time: Time.zone.local(2026, 12, 8, 23, 59))

      at(2026, 12, 7, 15, 0) { get_display }

      expect(response.parsed_body["tomorrow"]).to include("count" => 0, "first" => nil, "no_class_reason" => "Snow Day")
    end
  end

  describe "the finals and the term" do
    before { Flipper.enable_actor(FeatureFlags::DISPLAY_FEED, user) }

    it "lists the user's upcoming final exams with the days until each" do
      create(:final_exam, term: term, course: morning, crn: morning.crn, exam_date: Date.new(2026, 12, 17),
                          start_time: 800, end_time: 1000, location: "FCTW 212")
      create(:final_exam, term: term, crn: 99_999, exam_date: Date.new(2026, 12, 16))

      at(2026, 12, 7, 9, 30) { get_display }

      finals = response.parsed_body["finals"]
      expect(finals.size).to eq(1)
      expect(finals.first).to include("course" => "COMP 1001", "title" => "Data Structures",
                                      "date_label" => "Thu, Dec 17", "time" => "8:00 AM - 10:00 AM",
                                      "location" => "FCTW 212", "days_until" => 10)
    end

    # A saved course sets the term dates from the course dates (Term#course_dates_changed!),
    # so the term ends on the last day of the factory courses, December 15.
    it "names the term that covers today with its week" do
      at(2026, 12, 7, 9, 30) { get_display }

      expect(response.parsed_body["term"]).to include("name" => "Fall 2026", "week_label" => "Week 14 of 15",
                                                      "ends_label" => "Dec 15")
    end

    it "says that classes ended during finals week, not a week past the end" do
      at(2026, 12, 17, 9, 30) { get_display }

      expect(response.parsed_body["term"]).to include("name" => "Fall 2026", "week_label" => "Classes ended")
    end

    it "gives the start date of the next term during the break, not a negative week" do
      create(:term, year: 2027, season: :spring, start_date: Date.new(2027, 1, 19), end_date: Date.new(2027, 5, 7))

      at(2026, 12, 28, 9, 30) { get_display }

      expect(response.parsed_body["term"]).to include("name" => "Spring 2027", "week_label" => "Starts Jan 19")
    end
  end
end
