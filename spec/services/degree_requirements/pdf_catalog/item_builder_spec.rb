# frozen_string_literal: true

require "rails_helper"

RSpec.describe DegreeRequirements::PdfCatalog::ItemBuilder do
  def build(code, title = "", credits = nil) = described_class.build(code, title, credits, year_index: 1, season: "fall")

  describe ".code?" do
    it "accepts course codes and placeholder words" do
      expect(%w[COMP128 COMP1000 ELECTIVE ENGLISH]).to all(satisfy { |text| described_class.code?(text) })
      expect(described_class.code?("HSS ELECTIVE")).to be(true)
      expect(described_class.code?("COMP1100 or COMP2100")).to be(true)
      expect(described_class.code?("ELECTIVE*")).to be(true)
    end

    it "refuses headings and titles in capitals" do
      expect(%w[FACULTY MATLAB TOTAL]).to all(satisfy { |text| !described_class.code?(text) })
      expect(described_class.code?("TOTAL CREDITS")).to be(false)
    end
  end

  it "adds the minimum credits of the rows" do
    items = build("COMP128", "", 4) + build("ELECTIVE", "", "3-4") + build("MATH1776 & MATH1777")

    expect(described_class.total_credits(items)).to eq(7)
    expect(described_class.total_credits(build("MATH1776 & MATH1777"))).to be_nil
  end

  it "corrects the subject codes that the catalogs misspell" do
    expect(build("CONMM 890").first).to have_attributes(subject_code: "CONM", course_number: 890)
    expect(build("PMATH1030").first).to have_attributes(subject_code: "MATH", course_number: 1030)
    expect(build("ENGLISH1500").first).to have_attributes(subject_code: "ENGL", course_number: 1500)
  end

  it "builds a placeholder for a course slot named by its subject" do
    expect(described_class.code?("COMP46XX")).to be(true)
    expect(build("MGMTXXX", "Capstone", 4).first).to have_attributes(kind: "placeholder", label: "Capstone", min_credits: 4)
    expect(build("CIVEXXXX").first.label).to eq("CIVE Elective")
  end

  describe ".split_choice" do
    it "keeps a title with no course after \"or\"" do
      expect(described_class.split_choice("MGMT5500", "Senior Project OR Advanced Practicum"))
        .to eq([ "MGMT5500", "Senior Project OR Advanced Practicum" ])
    end
  end
end
