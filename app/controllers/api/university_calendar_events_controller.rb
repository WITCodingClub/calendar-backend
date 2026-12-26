# frozen_string_literal: true

module Api
  class UniversityCalendarEventsController < BaseController
    authenticate_with_token

    before_action :set_event, only: [ :show ]

    def index
      authorize UniversityCalendarEvent, :index?
      @events = policy_scope(UniversityCalendarEvent).includes(:term).upcoming.order(:start_time)

      @events = @events.where(category: params[:category]) if params[:category].present?

      if params[:categories].present?
        categories = params[:categories].is_a?(Array) ? params[:categories] : params[:categories].split(",")
        @events    = @events.by_categories(categories)
      end

      @events = filter_by_dates(@events)
      @events = filter_by_term(@events)
      return if performed?

      @events = @events.page(params[:page]).per(params[:per_page] || 25)

      render json: {
        events: @events.map { |e| UniversityCalendarEventSerializer.new(e).as_json },
        meta:   pagination_meta(@events)
      }
    end

    def show
      authorize @event
      render json: { event: UniversityCalendarEventSerializer.new(@event).as_json }
    end

    def categories
      authorize UniversityCalendarEvent, :index?

      counts = UniversityCalendarEvent.group(:category).count
      render json: {
        categories: UniversityCalendarEvent::SYNCABLE_CATEGORIES.map do |cat|
          { id: cat, name: cat.titleize, count: counts[cat] || 0 }
        end
      }
    end

    def holidays
      authorize UniversityCalendarEvent, :index?
      @holidays = UniversityCalendarEvent.holidays.includes(:term).upcoming.order(:start_time)

      @holidays = filter_by_term(@holidays)
      return if performed?

      @holidays = filter_by_dates(@holidays)

      render json: { holidays: @holidays.map { |h| UniversityCalendarEventSerializer.new(h).as_json } }
    end

    def sync
      authorize UniversityCalendarEvent, :sync?
      UniversityCalendar::SyncJob.perform_later
      TwentyFiveLive::SyncJob.perform_later
      render json: { message: "University calendar sync queued" }
    end

    private

    def set_event
      @event = UniversityCalendarEvent.find_by_public_id(params[:id])
      raise ActiveRecord::RecordNotFound, "UniversityCalendarEvent not found" unless @event
    end

    def filter_by_dates(events)
      return events unless params[:start_date].present? && params[:end_date].present?

      events.in_date_range(parse_date_param(:start_date), parse_date_param(:end_date))
    end

    # Renders 404 for an unknown term_id. Call "return if performed?" after it.
    def filter_by_term(events)
      return events if params[:term_id].blank?

      term = Term.find_by_public_id(params[:term_id].to_s)
      return events.for_term(term) if term

      render_error "Term not found", status: :not_found
      events
    end

    def parse_date_param(param_name)
      Date.iso8601(params[param_name])
    rescue ArgumentError, TypeError
      raise ActionController::BadRequest, "Invalid #{param_name}: use ISO 8601 format (YYYY-MM-DD)"
    end

    def pagination_meta(collection)
      {
        current_page: collection.current_page,
        total_pages:  collection.total_pages,
        total_count:  collection.total_count,
        per_page:     collection.limit_value
      }
    end
  end
end
