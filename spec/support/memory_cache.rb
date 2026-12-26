# frozen_string_literal: true

# The test environment has a null cache store. Tag an example or a group with
# :memory_cache to give it a real Rails.cache, or with
# :rack_attack_memory_store to give Rack::Attack a store that counts.
RSpec.configure do |config|
  config.around(:each, :memory_cache) do |example|
    original = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    example.run
  ensure
    Rails.cache = original
  end

  # Puts back the FailOpenStore from the initializer. Rails.cache alone breaks
  # the "cache store" examples of rack_attack_spec.rb that run after this one.
  config.around(:each, :rack_attack_memory_store) do |example|
    original = Rack::Attack.cache.store
    Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new
    example.run
  ensure
    Rack::Attack.cache.store = original
  end
end
