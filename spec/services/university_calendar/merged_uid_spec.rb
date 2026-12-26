# frozen_string_literal: true

require "rails_helper"

RSpec.describe UniversityCalendar::MergedUid do
  it "reads the first uid back" do
    expect(described_class.root("merged:a+b@example.test+3")).to eq("a+b@example.test")
    expect(described_class.root("one@example.test")).to be_nil
  end
end
