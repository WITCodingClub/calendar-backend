# frozen_string_literal: true

require "rails_helper"

RSpec.describe AcademicProfiles::PlanTerms do
  # Fall 2025 start, Spring 2027 current: the registering term is Fall 2027.
  let(:start) { 202610 }
  let(:current) { 202720 }

  def row(year, season, status: "open", elective_list: nil)
    { year: year, season: season, kind: "course", code: "WDGT #{year}#{season.size}00", elective_list: elective_list, status: status }
  end

  def call(rows, start_term_uid: start, current_term_uid: current)
    described_class.new(start_term_uid, current_term_uid: current_term_uid).call({ program: "widget-design-bs", requirements: rows })
  end

  it "puts each plan semester in its real term, in plan order, with when and estimated" do
    rows = [ row(3, "fall"), row(1, "spring"), row(1, "fall"), row(2, "spring"), row(2, "summer"), row(3, "spring") ]

    result = call(rows)

    expect(result[:start_term]).to eq("Fall 2025")
    expect(result[:timeline].map { |semester| semester.values_at(:term, :uid, :year, :season, :when, :estimated) }).to eq(
      [
        [ "Fall 2025", 202610, 1, "fall", "past", false ],
        [ "Spring 2026", 202620, 1, "spring", "past", false ],
        [ "Spring 2027", 202720, 2, "spring", "current", false ],
        # A summer term between the current term and the registering term is future.
        [ "Summer 2027", 202730, 2, "summer", "future", false ],
        [ "Fall 2027", 202810, 3, "fall", "registering", true ],
        [ "Spring 2028", 202820, 3, "spring", "future", true ]
      ]
    )
    expect(result[:expected_end]).to eq(term: "Spring 2028", estimated: true)
  end

  it "marks a semester co-op only when every row is in the Co-op list" do
    co_op = SharedElectiveList::CO_OP.name
    rows = [ row(3, "fall", elective_list: co_op), row(3, "spring", elective_list: co_op), row(3, "spring") ]

    expect(call(rows)[:timeline].map { |semester| semester.values_at(:term, :co_op) })
      .to eq([ [ "Fall 2027", true ], [ "Spring 2028", false ] ])
  end

  it "marks a semester co-op when its rows are co-op courses or a choice of them" do
    rows = [ row(3, "summer").merge(code: "COOP 3500"), row(4, "fall").merge(code: nil, kind: "choice", options: [ "COOP 3500", "COOP 4500" ]),
             row(4, "spring").merge(code: "COOP 2500") ]

    expect(call(rows)[:timeline].pluck(:co_op)).to eq([ true, true, false ])
  end

  it "marks a semester with only the optional co-op as co-op, and never a choice that names it" do
    rows = [ row(2, "summer").merge(code: "COOP 3000"), row(3, "summer").merge(code: "COOP 300"),
             row(4, "summer").merge(code: nil, kind: "choice", options: [ "COOP 3000", "WDGT 4300" ]) ]

    expect(call(rows)[:timeline].pluck(:co_op)).to eq([ true, true, false ])
  end

  it "gives each row its planned term, and marks open rows of the current term or earlier behind" do
    rows = [ row(1, "fall"), row(1, "fall", status: "done"), row(1, "spring", status: "in_progress"), row(2, "spring"),
             row(3, "fall") ]

    expect(call(rows)[:requirements].map { |r| r.values_at(:planned_term, :planned_term_uid, :behind) }).to eq(
      [
        [ "Fall 2025", 202610, true ],
        [ "Fall 2025", 202610, false ],
        [ "Spring 2026", 202620, false ],
        [ "Spring 2027", 202720, true ],
        [ "Fall 2027", 202810, false ]
      ]
    )
  end

  it "never marks a skipped optional co-op behind (#1070)" do
    rows = [ row(1, "summer").merge(code: "COOP 3000"), row(1, "spring") ]

    expect(call(rows)[:requirements].pluck(:code, :behind)).to eq([ [ "COOP 3000", false ], [ "WDGT 1600", true ] ])
  end

  it "gives a row with no plan semester no planned term, and never marks it behind" do
    list = { kind: "elective_list", elective_list: "Gear Electives", status: "open" }

    result = call([ list ])

    expect(result[:requirements].sole).to include(planned_term: nil, planned_term_uid: nil, behind: false)
    expect(result).to include(timeline: [], expected_end: nil)
  end

  it "has an empty timeline and no planned terms without a start term" do
    result = call([ row(1, "fall") ], start_term_uid: nil)

    expect(result).to include(start_term: nil, timeline: [], expected_end: nil)
    expect(result[:requirements].sole).to include(planned_term: nil, planned_term_uid: nil, behind: false)
  end

  it "has no when and no behind rows without a current term" do
    result = call([ row(1, "fall") ], current_term_uid: nil)

    expect(result[:timeline].sole).to include(term: "Fall 2025", when: nil)
    expect(result[:requirements].sole).to include(planned_term: "Fall 2025", behind: false)
  end

  it "uses the registering term of NextTermCourses: spring after a fall current term" do
    result = call([ row(2, "fall"), row(2, "spring") ], current_term_uid: 202710)

    expect(result[:timeline].pluck(:when)).to eq(%w[current registering])
  end
end
