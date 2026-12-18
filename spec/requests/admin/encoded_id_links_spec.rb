# frozen_string_literal: true

require "rails_helper"

# encoded_ids 2 rejects a raw database id in .find. These specs follow the links
# that the admin pages render, so a view that puts record.id in a URL fails here.
RSpec.describe "Admin links that use encoded ids", type: :request do
  include ActiveJob::TestHelper

  let(:admin) { create(:user, :super_admin) }

  before do
    stub_request(:get, "https://api.github.com/repos/WITCodingClub/calendar/releases/latest")
      .to_return(status: 200, body: { tag_name: "v0.0.0" }.to_json)
    sign_in admin
  end

  def form_action(text)
    Nokogiri::HTML(response.body).css("form").map { |form| form["action"] }
      .find { |action| action&.include?(text) && !action.end_with?("/refresh") }
  end

  it "deletes a calendar from the calendar list" do
    calendar = create(:course_calendar)

    get admin_calendars_path
    action = form_action("/admin/calendars/")
    expect(action).not_to end_with("/#{calendar.id}")

    delete action

    expect(CourseCalendar.exists?(calendar.id)).to be(false)
  end

  it "revokes an OAuth credential from the user page" do
    user = create(:user)
    credential = create(:oauth_credential, user: user)

    get admin_user_path(user)
    action = form_action("/oauth_credentials/")
    expect(action).not_to end_with("/oauth_credentials/#{credential.id}")

    delete action

    expect(flash[:notice]).to include("is being revoked")
  end

  it "filters finals schedules by the term the filter offers" do
    schedule = create(:finals_schedule)

    get admin_finals_schedules_path
    value = Nokogiri::HTML(response.body).css("select[name=term_id] option").map { |option| option["value"] }.compact_blank.first
    expect(value).to eq(schedule.term.to_param)

    get admin_finals_schedules_path(term_id: value)

    expect(response).to have_http_status(:ok)
  end
end
