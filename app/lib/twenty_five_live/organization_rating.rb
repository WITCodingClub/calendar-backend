# frozen_string_literal: true

module TwentyFiveLive
  class OrganizationRating
    ORGANIZATION_RATINGS = [
      { rating_id: 6, rating_name: "None",                  sort_order: 1, defn_state: 1 },
      { rating_id: 2, rating_name: "Do Not Allow Bookings", sort_order: 2, defn_state: 1 },
      { rating_id: 3, rating_name: "Inactive or Frozen",    sort_order: 3, defn_state: 1 },
      { rating_id: 4, rating_name: "On Probation",          sort_order: 4, defn_state: 1 },
      { rating_id: 5, rating_name: "Pay In Advance",        sort_order: 5, defn_state: 1 }
    ].freeze
  end
end
