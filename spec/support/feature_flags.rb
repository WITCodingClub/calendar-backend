# frozen_string_literal: true

# Turns on a flag for an example tagged with its name: :degree_planning
# (#944), :schedule_builder (#997), or :semantic_search. Flipper's own test
# hook removes every flag before each example, so nothing turns them off.
RSpec.configure do |config|
  [ FeatureFlags::DEGREE_PLANNING, FeatureFlags::SCHEDULE_BUILDER, FeatureFlags::SEMANTIC_SEARCH ].each do |flag|
    config.before(:each, flag) { Flipper.enable(flag) }
  end
end
