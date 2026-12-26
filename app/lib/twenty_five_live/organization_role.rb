# frozen_string_literal: true

module TwentyFiveLive
  class OrganizationRole
    ORGANIZATION_ROLES = [
      { role_id:  4, role_name: "Athletics Assistant Coach", sort_order: 1, defn_state: 1 },
      { role_id:  3, role_name: "Athletics Coach",           sort_order: 2, defn_state: 1 },
      { role_id: -1, role_name: "Billing Contact",           sort_order: 3, defn_state: 1 },
      { role_id:  2, role_name: "Scheduling Contact",        sort_order: 4, defn_state: 1 },
      { role_id: -2, role_name: "No Role",                   sort_order: 5, defn_state: 1 }
    ].freeze
  end
end
