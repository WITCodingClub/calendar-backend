# frozen_string_literal: true

require "rails_helper"

RSpec.describe FinalsSchedulePolicy do
  let(:record) { build(:finals_schedule) }

  it_behaves_like "an admin-only policy", %i[confirm_replace? process_schedule?]
end
