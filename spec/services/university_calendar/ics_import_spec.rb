# frozen_string_literal: true

require "rails_helper"

RSpec.describe UniversityCalendar::IcsImport, type: :service do
  let(:feed_url) { described_class::ICS_FEED_URL }

  def stub_feed(fixture, url: feed_url, status: 200)
    stub_request(:get, url).to_return(status: status, body: file_fixture("university_calendar/#{fixture}").read)
  end

  def event_for(uid) = UniversityCalendarEvent.find_by!(ics_uid: uid)

  def at(*args) = Time.zone.local(*args)

  let!(:fall_term) do
    create(:term, year: 2026, season: :fall, start_date: Date.new(2026, 8, 31), end_date: Date.new(2026, 12, 18))
  end

  describe ".backfill_url" do
    it "adds the date range to the feed URL" do
      url = described_class.backfill_url(Date.new(2026, 1, 5), Time.zone.local(2026, 5, 1))

      expect(url).to eq("#{feed_url}?startdt=2026-01-05&enddt=2026-05-01")
    end
  end

  describe "#call" do
    context "with a normal feed" do
      let!(:request) { stub_feed("feed.ics") }
      let(:result) { described_class.call }

      it "creates one event for each usable entry and reports the counts" do
        expect { result }.to change(UniversityCalendarEvent, :count).by(11)

        expect(result).to include(created: 11, updated: 0, unchanged: 0, cancelled: 0, merged: 1, errors: [])
        expect(request).to have_been_requested.once
      end

      it "lists each changed category once" do
        expect(result[:changed_categories]).to match_array(
          %w[exhibit holiday deadline campus_event study_day term_dates graduation]
        )
      end

      it "stores a timed event with its decoded text, recurrence and organization" do
        result
        event = event_for("robotics-showcase@example.test")

        expect(event).to have_attributes(
          summary:        "Robotics Club Showcase & Demo",
          location:       "Example Hall Room 101",
          category:       "exhibit",
          all_day:        false,
          organization:   "Student Affairs",
          academic_term:  "Fall 2026",
          event_type_raw: "Student Showcase",
          recurrence:     [ "RRULE:FREQ=WEEKLY;COUNT=3" ],
          source_url:     feed_url,
          term:           fall_term
        )
        expect(event.start_time).to eq(at(2026, 9, 15, 14))
        expect(event.end_time).to eq(at(2026, 9, 15, 16))
        expect(event.last_fetched_at).to be_present
      end

      it "strips markup from the description and swaps in the full title" do
        result

        expect(event_for("robotics-showcase@example.test").description)
          .to eq("Event Name: Robotics Club Showcase & Demo\nJoin the club for demos & snacks.")
      end

      it "stores no recurrence for a single event" do
        result

        expect(event_for("campus-fair@example.test").recurrence).to be_nil
      end

      it "treats a DATE value as an all-day event that covers whole days" do
        result
        event = event_for("labor-day@example.test")

        expect(event).to have_attributes(category: "holiday", all_day: true)
        expect(event.start_time).to eq(at(2026, 9, 7).beginning_of_day)
        expect(event.end_time).to eq(at(2026, 9, 7).end_of_day.change(usec: 999_999))
      end

      it "treats the Microsoft all-day flag as an all-day event" do
        result
        event = event_for("campus-fair@example.test")

        expect(event).to have_attributes(category: "campus_event", all_day: true)
        expect(event.start_time).to eq(at(2026, 10, 1).beginning_of_day)
      end

      it "treats a noon start with a late-night end as an all-day event" do
        result
        event = event_for("withdraw-deadline@example.test")

        expect(event).to have_attributes(category: "deadline", all_day: true)
        expect(event.start_time).to eq(at(2026, 11, 6).beginning_of_day)
        expect(event.end_time.to_date).to eq(Date.new(2026, 11, 6))
      end

      it "ends an event that has no end time at its start time" do
        result
        event = event_for("commencement@example.test")

        expect(event).to have_attributes(category: "graduation", all_day: false)
        expect(event.end_time).to eq(event.start_time)
      end

      it "falls back to the Event Name field when the summary is empty" do
        result

        expect(event_for("alumni-mixer@example.test").summary).to eq("Alumni Mixer")
      end

      it "merges back-to-back all-day events with the same title into one event" do
        result
        event = event_for("merged:study-day-one@example.test+2")

        expect(event).to have_attributes(summary: "Study Day", category: "study_day", all_day: true)
        expect(event.start_time).to eq(at(2026, 12, 10).beginning_of_day)
        # The feed's DATE end is exclusive, so the importer stores the day before it as the last day.
        expect(event.end_time.to_date).to eq(Date.new(2026, 12, 11))
        expect(UniversityCalendarEvent.exists?(ics_uid: "study-day-two@example.test")).to be(false)
      end

      it "uses the date to pick a term for a boundary event and corrects the title" do
        result
        event = event_for("classes-begin@example.test")

        expect(event).to have_attributes(category: "term_dates", term: fall_term, academic_term: "Spring 2026")
        expect(event.summary).to eq("Classes Begin for Fall 2026")
      end

      it "assigns the fall term to a January event that names Fall" do
        result

        expect(event_for("grade-deadline@example.test").term).to eq(fall_term)
      end

      it "falls back to the term that holds the date when the term name has no season" do
        result

        expect(event_for("orientation-panel@example.test").term).to eq(fall_term)
        expect(event_for("orientation-evening@example.test").term).to eq(fall_term)
      end

      it "leaves the term empty when no term holds the date" do
        result

        expect(event_for("commencement@example.test").term).to be_nil
      end

      it "reports every event as unchanged on a second run" do
        described_class.call
        second = described_class.call

        expect(second).to include(created: 0, updated: 0, unchanged: 11, errors: [])
        expect(UniversityCalendarEvent.count).to eq(11)
      end
    end

    context "with events from different seasons" do
      let!(:spring_term) { create(:term, year: 2027, season: :spring) }
      let!(:summer_term) { create(:term, year: 2026, season: :summer) }

      before do
        stub_feed("seasons.ics")
        described_class.call
      end

      it "picks the term by the season and year in the term name" do
        expect(event_for("add-drop-spring@example.test").term).to eq(spring_term)
        expect(event_for("registration-summer@example.test").term).to eq(summer_term)
      end

      it "rewrites a term in the title when the date belongs to the same season of another year" do
        event = event_for("classes-end-last-year@example.test")

        expect(event.term).to eq(fall_term)
        expect(event.summary).to eq("Classes End for Fall 2026")
      end

      it "keeps a title that does not name a term, even when the date belongs to another season" do
        event = event_for("classes-begin-spring@example.test")

        expect(event.term).to eq(fall_term)
        expect(event.summary).to eq("Classes Begin")
      end
    end

    context "with a term name that carries a year" do
      let!(:fall_2025) { create(:term, year: 2025, season: :fall) }
      let!(:spring_2026) { create(:term, year: 2026, season: :spring) }
      let!(:spring_2027) { create(:term, year: 2027, season: :spring) }

      before do
        stub_feed("term_years.ics")
        described_class.call
      end

      it "uses the year in the term name for a fall term named before it starts" do
        expect(event_for("registration-fall-2026@example.test").term).to eq(fall_term)
      end

      it "uses the year in the term name for a spring term named in the fall" do
        expect(event_for("registration-spring-2027@example.test").term).to eq(spring_2027)
      end

      it "guesses the year from the date when the term name has no year" do
        expect(event_for("registration-fall-noyear@example.test").term).to eq(fall_2025)
      end
    end

    context "when the feed URL uses the webcal scheme" do
      it "fetches it over https" do
        request = stub_feed("empty_calendar.ics")

        described_class.call(ics_url: feed_url.sub("https://", "webcal://"))

        expect(request).to have_been_requested
      end
    end

    context "when an event already exists" do
      it "updates it in place when the feed changes it" do
        existing = create(:university_calendar_event,
                          ics_uid:    "robotics-showcase@example.test",
                          summary:    "Robotics Club Showcase",
                          location:   "Old Room",
                          category:   "campus_event",
                          start_time: at(2026, 9, 15, 14),
                          end_time:   at(2026, 9, 15, 16))
        stub_feed("updated_event.ics")

        result = described_class.call

        expect(result).to include(created: 0, updated: 1, unchanged: 0)
        expect(existing.reload).to have_attributes(location: "Example Hall Room 202", organization: "Student Affairs", term: fall_term)
        expect(existing.start_time).to eq(at(2026, 9, 15, 15))
        expect(result[:changed_categories]).to eq([ "campus_event" ])
      end

      it "moves a finals schedule announcement out of finals and counts both categories as changed" do
        existing = create(:university_calendar_event,
                          ics_uid:    "finals-schedule-announcement@example.test",
                          summary:    "Spring 2027 Final Exam Schedule Available to Students",
                          category:   "finals",
                          start_time: at(2027, 2, 22).beginning_of_day,
                          end_time:   at(2027, 2, 22).end_of_day)
        stub_feed("finals_schedule_announcement.ics")

        result = described_class.call

        expect(existing.reload.category).to eq("academic")
        expect(result).to include(updated: 1)
        expect(result[:changed_categories]).to contain_exactly("academic", "finals")
      end

      it "skips a new entry that closely resembles another event on the same day" do
        create(:university_calendar_event,
               ics_uid:    "other-source@example.test",
               summary:    "Campus Fair 2026",
               category:   "campus_event",
               start_time: at(2026, 10, 1).beginning_of_day,
               end_time:   at(2026, 10, 1).end_of_day)
        stub_feed("feed.ics")

        result = described_class.call

        expect(result).to include(created: 10, unchanged: 1)
        expect(UniversityCalendarEvent.exists?(ics_uid: "campus-fair@example.test")).to be(false)
      end

      it "turns single-day events into the merged event and removes the extra days" do
        first = create(:university_calendar_event, ics_uid: "study-day-one@example.test", summary: "Study Day",
                                                   category: "study_day", all_day: true,
                                                   start_time: at(2026, 12, 10).beginning_of_day,
                                                   end_time: at(2026, 12, 10).end_of_day)
        create(:university_calendar_event, ics_uid: "study-day-two@example.test", summary: "Study Day",
                                           category: "study_day", all_day: true,
                                           start_time: at(2026, 12, 11).beginning_of_day,
                                           end_time: at(2026, 12, 11).end_of_day)
        stub_feed("merged_study_days.ics")

        result = described_class.call

        expect(result).to include(created: 1, updated: 1, merged: 1)
        expect(first.reload.ics_uid).to eq("merged:study-day-one@example.test+2")
        expect(first.description).to eq("Library stays open late.")
        expect(UniversityCalendarEvent.pluck(:ics_uid))
          .to contain_exactly("merged:study-day-one@example.test+2", "study-day-far@example.test")
      end
    end

    # The feed lists a break as one entry per day and drops each day when it is past.
    context "when a break is on and the feed dropped its past days" do
      around { |example| travel_to(at(2026, 12, 26, 2)) { example.run } }

      before { stub_feed("break_in_progress.ics") }

      def stored_break(uid, first, last, **attributes)
        create(:university_calendar_event, ics_uid: uid, summary: "University Holiday All Offices Closed", category: "holiday",
                                           all_day: true, academic_term: "Fall", start_time: first.beginning_of_day,
                                           end_time: last.end_of_day, **attributes)
      end

      it "keeps the stored event and its start" do
        stored = stored_break("merged:holiday-23@example.test+5", at(2026, 12, 23), at(2026, 12, 27))

        described_class.call

        expect(UniversityCalendarEvent.sole).to eq(stored)
        expect(stored.reload).to have_attributes(ics_uid: "merged:holiday-23@example.test+5",
                                                 start_time: at(2026, 12, 23), end_time: be_within(1.second).of(at(2026, 12, 28).end_of_day))
        expect(described_class.call).to include(created: 0, updated: 0, unchanged: 1)
      end

      it "keeps an event that was added by hand without a term" do
        stored = stored_break("manual:winter-break", at(2026, 12, 23), at(2026, 12, 28), academic_term: nil)

        described_class.call

        expect(UniversityCalendarEvent.sole).to eq(stored)
        expect(stored.reload).to have_attributes(ics_uid: "manual:winter-break", start_time: at(2026, 12, 23))
      end

      it "removes a duplicate that an earlier import stored and counts the category as changed" do
        stored = stored_break("merged:holiday-23@example.test+6", at(2026, 12, 23), at(2026, 12, 28))
        stored_break("merged:holiday-26@example.test+3", at(2026, 12, 26), at(2026, 12, 28))

        result = described_class.call

        expect(UniversityCalendarEvent.sole).to eq(stored)
        expect(stored.reload.start_time).to eq(at(2026, 12, 23))
        expect(result).to include(updated: 1, changed_categories: [ "holiday" ])
      end

      it "stores a separate event when the stored one names another term" do
        stored_break("other-term@example.test", at(2026, 12, 23), at(2026, 12, 26), academic_term: "Spring")

        expect { described_class.call }.to change(UniversityCalendarEvent, :count).by(1)
      end
    end

    context "when a break that has not started changes" do
      around { |example| travel_to(at(2026, 12, 1)) { example.run } }

      before { stub_feed("break_in_progress.ics") }

      it "moves the start and the end to the days in the feed" do
        stored = create(:university_calendar_event, ics_uid: "merged:holiday-23@example.test+7", category: "holiday",
                                                    summary: "University Holiday All Offices Closed", all_day: true,
                                                    academic_term: "Fall", start_time: at(2026, 12, 23),
                                                    end_time: at(2026, 12, 29).end_of_day)

        described_class.call

        expect(UniversityCalendarEvent.sole).to eq(stored)
        expect(stored.reload).to have_attributes(ics_uid: "merged:holiday-26@example.test+3", start_time: at(2026, 12, 26))
        expect(stored.end_time.to_date).to eq(Date.new(2026, 12, 28))
      end
    end

    context "when stored events are close to other all-day events" do
      before { travel_to(at(2026, 12, 1)) }

      # days: [uid, first day, last day, title, term]
      def feed_of(*days, url: feed_url)
        entries = days.map do |uid, first, last, title = "Study Day", term = "Fall"|
          <<~ICS
            BEGIN:VEVENT
            UID:#{uid}
            SUMMARY:#{title}
            DTSTART;VALUE=DATE:#{first.strftime('%Y%m%d')}
            DTEND;VALUE=DATE:#{(last + 1).strftime('%Y%m%d')}
            #{"X-TRUMBA-CUSTOMFIELD;NAME=\"Academic Term\";ID=1;TYPE=SingleLine:#{term}\n" if term}END:VEVENT
          ICS
        end
        stub_request(:get, url).to_return(body: "BEGIN:VCALENDAR\nVERSION:2.0\n#{entries.join}END:VCALENDAR\n")
      end

      def dec(day) = Date.new(2026, 12, day)

      def stored(uid, first, last, **attributes)
        create(:university_calendar_event, ics_uid: uid, summary: "Study Day", category: "study_day", all_day: true,
                                           academic_term: "Fall", start_time: first.beginning_of_day, end_time: last.end_of_day, **attributes)
      end

      def stored_days = UniversityCalendarEvent.order(:start_time).map { |event| [ event.ics_uid, event.start_time.day, event.end_time.day ] }

      it "keeps two runs of one feed apart when only one names a term" do
        feed_of([ "a", dec(10), dec(10), "Study Day", nil ], [ "b", dec(11), dec(11) ])

        2.times { described_class.call }

        expect(stored_days).to eq([ [ "a", 10, 10 ], [ "b", 11, 11 ] ])
        expect(described_class.call).to include(created: 0, updated: 0)
      end

      it "joins days whose titles differ only in spaces" do
        feed_of([ "a", dec(10), dec(10), "Holiday Offices Closed" ], [ "b", dec(11), dec(11), "Holiday  Offices Closed" ])

        described_class.call

        expect(stored_days).to eq([ [ "merged:a+2", 10, 11 ] ])
      end

      it "does not take the row of an event that moved in the same feed" do
        stored("a", dec(10), dec(10))
        feed_of([ "a", dec(17), dec(17) ], [ "b", dec(11), dec(11) ])

        described_class.call

        expect(stored_days).to eq([ [ "b", 11, 11 ], [ "a", 17, 17 ] ])
      end

      it "finds a run by its first day when the title and the day count change" do
        stored("merged:a+2", dec(10), dec(11))
        feed_of([ "a", dec(10), dec(10), "Study Days" ], [ "b", dec(11), dec(11), "Study Days" ], [ "c", dec(12), dec(12), "Study Days" ])

        described_class.call

        expect(stored_days).to eq([ [ "merged:a+3", 10, 12 ] ])
      end

      it "keeps the text and the days of an event that was added by hand" do
        manual = stored("manual:study", dec(9), dec(12), academic_term: nil, description: "Added by hand")
        stored("a", dec(10), dec(10))
        feed_of([ "a", dec(10), dec(10) ])

        described_class.call

        expect(stored_days).to eq([ [ "manual:study", 9, 12 ] ])
        expect(manual.reload).to have_attributes(description: "Added by hand", academic_term: nil)
        expect(described_class.call).to include(created: 0, updated: 0)
      end

      it "does not remove the days that are outside the range of a backfill" do
        stored("merged:a+4", dec(9), dec(12))
        url = described_class.backfill_url(dec(10), dec(11))
        feed_of([ "b", dec(10), dec(10) ], [ "c", dec(11), dec(11) ], url: url)

        described_class.call(ics_url: url)

        expect(stored_days).to eq([ [ "merged:a+4", 9, 12 ] ])
      end

      [ [ 10, 17 ], [ 17, 10 ], [ 10, 11 ] ].each do |from, to|
        it "moves an event from Dec #{from} to Dec #{to} in a backfill and does not stretch it" do
          stored("a", dec(from), dec(from))
          url = described_class.backfill_url(dec(1), dec(31))
          feed_of([ "a", dec(to), dec(to) ], url: url)

          described_class.call(ics_url: url)

          expect(stored_days).to eq([ [ "a", to, to ] ])
        end
      end

      it "keeps the days of a duplicate that are outside the range of a backfill" do
        stored("merged:a+3", dec(9), dec(11))
        stored("merged:b+3", dec(10), dec(12))
        url = described_class.backfill_url(dec(9), dec(10))
        feed_of([ "a", dec(9), dec(9) ], [ "c", dec(10), dec(10) ], url: url)

        described_class.call(ics_url: url)

        expect(UniversityCalendarEvent.sole.start_time.day).to eq(9)
        expect(UniversityCalendarEvent.sole.end_time.day).to eq(12)
      end

      it "removes the row of a day that joined the run when its term changed" do
        stored("a", dec(10), dec(10))
        stored("b", dec(11), dec(11), academic_term: nil)
        feed_of([ "a", dec(10), dec(10) ], [ "b", dec(11), dec(11) ])

        described_class.call

        expect(stored_days).to eq([ [ "merged:a+2", 10, 11 ] ])
      end

      it "keeps the past days of a feed event that repeats an event added by hand" do
        stored("manual:study", dec(10), dec(11), academic_term: nil)
        stored("merged:a+5", dec(8), dec(12))
        feed_of([ "d", dec(11), dec(11) ], [ "e", dec(12), dec(12) ])

        travel_to(at(2026, 12, 11))
        described_class.call

        expect(stored_days).to eq([ [ "manual:study", 8, 12 ] ])
      end
    end

    context "when the feed cancels events" do
      it "removes the stored event, the merged event it started, and ignores unknown UIDs" do
        create(:university_calendar_event, ics_uid: "robotics-showcase@example.test", category: "exhibit")
        create(:university_calendar_event, ics_uid: "merged:study-day-one@example.test+2", category: "study_day",
                                           summary: "Study Day")
        survivor = create(:university_calendar_event, ics_uid: "kept@example.test", summary: "Kept Event")
        stub_feed("cancelled_events.ics")

        result = described_class.call

        expect(result).to include(cancelled: 2, created: 0, updated: 0)
        expect(result[:changed_categories]).to match_array(%w[exhibit study_day])
        expect(UniversityCalendarEvent.all).to contain_exactly(survivor)
      end

      it "does not count a stored event that has no category as a changed category" do
        create(:university_calendar_event, ics_uid: "robotics-showcase@example.test", category: nil)
        stub_feed("cancelled_events.ics")

        result = described_class.call

        expect(result).to include(cancelled: 1, changed_categories: [])
      end
    end

    context "with a feed that has no events" do
      it "returns empty counts for an empty response body" do
        stub_request(:get, feed_url).to_return(status: 200, body: "")

        expect(described_class.call).to include(created: 0, errors: [])
      end
    end

    context "with malformed input" do
      it "reports an entry that cannot be saved and keeps the valid ones" do
        body = file_fixture("university_calendar/duplicate_uid.ics").read.sub("Astronomy Night", "")
        stub_request(:get, feed_url).to_return(status: 200, body: body)

        result = described_class.call

        expect(result[:created]).to eq(1)
        expect(result[:errors].size).to eq(1)
        expect(result[:errors].first).to match(/\AError saving event repeat@example\.test: .*Summary/)
      end

      it "reports an entry that fails while it is read and keeps going" do
        stub_feed("feed.ics")
        # No feed entry that the ICS parser accepts makes the read fail, so the
        # spec forces one error in the read of the first entry.
        calls = 0
        allow_any_instance_of(described_class).to receive(:clean_description).and_wrap_original do |original, *args| # rubocop:disable RSpec/AnyInstance
          calls += 1
          raise ArgumentError, "bad description" if calls == 1

          original.call(*args)
        end

        result = described_class.call

        expect(result[:errors]).to eq([ "Error processing event robotics-showcase@example.test: bad description" ])
        expect(result[:created]).to eq(10)
      end
    end

    context "when the same UID appears twice in one feed" do
      it "keeps one event and lets the later entry update it" do
        stub_feed("duplicate_uid.ics")

        result = described_class.call

        expect(result).to include(created: 1, updated: 1, errors: [])
        expect(event_for("repeat@example.test").summary).to eq("Astronomy Night")
      end
    end

    context "when the download fails" do
      it "retries a busy server and sends the bot user agent" do
        request = stub_request(:get, feed_url).with(headers: { "User-Agent" => HttpFetcher::USER_AGENT })
                                              .to_return({ status: 503 }, { status: 200, body: file_fixture("university_calendar/feed.ics").read })

        described_class.call

        expect(request).to have_been_requested.twice
      end

      it "raises with the HTTP status for a missing feed" do
        stub_request(:get, feed_url).to_return(status: 404, body: "")

        expect { described_class.call }.to raise_error(described_class::FetchError, /HTTP 404/)
      end

      it "raises a fetch error when the request times out" do
        stub_request(:get, feed_url).to_timeout

        expect { described_class.call }.to raise_error(described_class::FetchError)
      end
    end
  end
end
