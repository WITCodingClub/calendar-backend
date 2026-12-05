# frozen_string_literal: true

module McpTools
  # JSON Schemas for the structured results of the MCP tools (each tool's
  # output_schema). Clients use them to check and read a result, and the MCP
  # spec says a result must conform to the schema its tool declares.
  #
  # The shapes follow the serializers and query objects that build the
  # results. When a serializer changes, change its schema here in the same PR:
  # spec/services/mcp_tools/output_schemas_spec.rb calls every tool and
  # checks the result against its schema.
  #
  # Rules: a key that can hold nil is nullable, `required` lists only the
  # keys that are always present, and objects take more keys, so a new field
  # does not break a client.
  module Schemas
    # An object schema. Every key is required, except the optional ones: keys
    # that a result can leave out. Pass the properties as a Hash, or as
    # keywords when no property is named optional.
    def self.object(properties = {}, optional: [], **more)
      properties = properties.merge(more)
      { type: "object", properties: properties, required: (properties.keys - optional).map(&:to_s) }
    end

    # The schema, or null.
    def self.nullable(schema)
      schema.merge(type: [ *Array(schema[:type]), "null" ])
    end

    def self.array(items) = { type: "array", items: items }

    STRING    = { type: "string" }.freeze
    INTEGER   = { type: "integer" }.freeze
    NUMBER    = { type: "number" }.freeze
    BOOLEAN   = { type: "boolean" }.freeze
    DATE      = { type: "string", format: "date" }.freeze
    DATE_TIME = { type: "string", format: "date-time" }.freeze
    # A 24-hour time, HH:MM.
    TIME      = { type: "string", pattern: "^([01][0-9]|2[0-3]):[0-5][0-9]$" }.freeze
    # A busy block that runs to midnight ends at "24:00" (BusyBlocks).
    BUSY_TIME = { type: "string", pattern: "^(([01][0-9]|2[0-3]):[0-5][0-9]|24:00)$" }.freeze
    DAY       = { type: "string", enum: Course::MeetingTime.day_of_weeks.keys }.freeze

    STRINGS  = array(STRING).freeze
    INTEGERS = array(INTEGER).freeze

    # Paging of a list tool (BaseTool#page_meta).
    PAGE_META = object(
      page:        INTEGER,
      per_page:    INTEGER,
      total_count: INTEGER,
      total_pages: INTEGER
    ).freeze

    # Catalog::TermSerializer. It leaves out a nil date or section count.
    TERM = object(
      {
        uid:           INTEGER,
        name:          STRING,
        season:        STRING,
        year:          INTEGER,
        start_date:    DATE,
        end_date:      DATE,
        section_count: INTEGER
      },
      optional: %i[start_date end_date section_count]
    ).freeze

    TERM_REF = object(uid: INTEGER, name: STRING).freeze

    SUBJECT = object(subject: STRING, code: STRING, section_count: INTEGER).freeze

    # Catalog::Fields.rmp. Nil when there are no ratings.
    RMP = nullable(
      object(
        id:                       nullable(STRING),
        avg_rating:               nullable(NUMBER),
        avg_difficulty:           nullable(NUMBER),
        num_ratings:              INTEGER,
        would_take_again_percent: nullable(NUMBER)
      )
    ).freeze

    # Catalog::InstructorSerializer.
    INSTRUCTOR = object(
      pub_id:     STRING,
      name:       STRING,
      first_name: STRING,
      last_name:  STRING,
      title:      nullable(STRING),
      department: nullable(STRING),
      school:     nullable(STRING),
      rmp:        RMP
    ).freeze

    # Catalog::MeetingTimeSerializer.
    MEETING_TIME = object(
      day:              DAY,
      day_of_week:      { type: "integer", minimum: 0, maximum: 6 },
      begin_time:       TIME,
      end_time:         TIME,
      begin_time_12h:   STRING,
      end_time_12h:     STRING,
      duration_minutes: INTEGER,
      meeting_type:     { type: "string", enum: Course::MeetingTime.meeting_schedule_types.keys },
      all_day:          BOOLEAN,
      location:         nullable(
        object(
          display:  nullable(STRING),
          building: object(abbreviation: STRING, name: STRING),
          rooms:    array(object(number: STRING, floor: INTEGER))
        )
      )
    ).freeze

    # A node of a prerequisite tree (CatalogCourse): and/or with operands, a
    # course, or a placement test. A course node from
    # Catalog::CourseSerializer also has code, title, and linked.
    PREREQUISITE = {
      type:       "object",
      properties: {
        type:          { type: "string", enum: %w[and or course test] },
        operands:      array({ type: "object" }),
        subject_code:  STRING,
        course_number: INTEGER,
        code:          STRING,
        title:         nullable(STRING),
        linked:        BOOLEAN,
        min_grade:     nullable(STRING),
        level:         nullable(STRING),
        name:          STRING,
        score:         nullable(STRING)
      },
      required:   %w[type]
    }.freeze

    # Catalog::SectionLinks.
    LINKED = object(
      required:   BOOLEAN,
      identifier: nullable(STRING),
      source:     { type: "string", enum: %w[banner link_identifier] },
      crns:       INTEGERS,
      pub_ids:    STRINGS,
      options:    array(INTEGERS)
    ).freeze

    # Catalog::ScheduleRules.totals: check_schedule and find_schedules.
    SCHEDULE_TOTALS = object(
      credit_hours:         INTEGER,
      days:                 array(DAY),
      earliest_start:       nullable(TIME),
      latest_end:           nullable(TIME),
      meetings_before_nine: INTEGER
    ).freeze

    # Catalog::ScheduleCheck#call.
    SCHEDULE_CHECK = object(
      term:          TERM_REF,
      sections:      array(
        object(
          crn:           INTEGER,
          course_code:   STRING,
          title:         STRING,
          schedule_type: STRING,
          credit_hours:  nullable(INTEGER),
          meeting_times: array(object(day: DAY, begin_time: TIME, end_time: TIME))
        )
      ),
      not_found:     INTEGERS,
      cancelled:     INTEGERS,
      conflicts:     array(
        object(crns: INTEGERS, day: DAY, times: STRINGS)
      ),
      link_problems: array(
        object(
          crn:             INTEGER,
          source:          LINKED[:properties][:source],
          partner_crns:    INTEGERS,
          partner_options: array(INTEGERS),
          problem:         { type: "string", enum: %w[missing_partner unverified_link] },
          message:         STRING
        )
      ),
      duplicates:    array(object(course_code: STRING, crns: INTEGERS)),
      totals:        SCHEDULE_TOTALS
    ).freeze

    # Catalog::ScheduleOptions::Finder#call.
    SCHEDULE_OPTIONS = object(
      term:        TERM_REF,
      count:       INTEGER,
      capped:      BOOLEAN,
      schedules:   array(
        object(
          rank:       INTEGER,
          score:      NUMBER,
          crns:       STRINGS,
          courses:    array(object(code: STRING, crns: STRINGS)),
          highlights: STRINGS,
          avoid_hits: INTEGER,
          totals:     SCHEDULE_TOTALS
        )
      ),
      relax:       array(
        object(
          preference: { type: "string", enum: Catalog::ScheduleOptions::Preferences::RELAXABLE.map(&:to_s) },
          label:      STRING,
          count:      INTEGER
        )
      ),
      not_offered: STRINGS
    ).freeze

    # Catalog::SectionSerializer. Catalog::CourseSerializer leaves out course.
    SECTION_PROPERTIES = {
      crn:                INTEGER,
      pub_id:             STRING,
      term:               TERM_REF,
      subject:            STRING,
      subject_code:       STRING,
      course_number:      INTEGER,
      section_number:     STRING,
      course_code:        STRING,
      title:              STRING,
      schedule_type:      STRING,
      schedule_type_code: nullable(STRING),
      credit_hours:       nullable(INTEGER),
      grade_mode:         nullable(STRING),
      status:             { type: "string", enum: %w[active cancelled] },
      seats:              object(capacity: nullable(INTEGER), available: nullable(INTEGER)),
      waitlist:           object(capacity: nullable(INTEGER), available: nullable(INTEGER)),
      linked:             LINKED,
      cross_list:         nullable(
        object(
          identifier: STRING,
          crns:       INTEGERS,
          seats:      object(capacity: nullable(INTEGER), available: nullable(INTEGER))
        )
      ),
      part_of_term:       nullable(STRING),
      campus:             nullable(STRING),
      start_date:         DATE,
      end_date:           DATE,
      instructors:        array(INSTRUCTOR),
      meeting_times:      array(MEETING_TIME),
      final_exam:         nullable(
        object(date: DATE, start_time: nullable(TIME), end_time: nullable(TIME), location: nullable(STRING))
      ),
      course:             nullable(
        object(
          code:              STRING,
          description:       nullable(STRING),
          prerequisites:     nullable(PREREQUISITE),
          typically_offered: STRINGS
        )
      )
    }.freeze
    SECTION = object(SECTION_PROPERTIES, optional: %i[course]).freeze

    # Catalog::CourseSerializer.summary.
    COURSE_SUMMARY_PROPERTIES = {
      code:              STRING,
      subject_code:      STRING,
      course_number:     INTEGER,
      title:             nullable(STRING),
      credit_hours:      nullable(INTEGER),
      typically_offered: STRINGS
    }.freeze
    COURSE_SUMMARY = object(COURSE_SUMMARY_PROPERTIES).freeze

    # Catalog::CourseSerializer. sections is there only with a term.
    COURSE_PROPERTIES = COURSE_SUMMARY_PROPERTIES.merge(
      description:         nullable(STRING),
      prerequisites:       nullable(PREREQUISITE),
      corequisites:        array(PREREQUISITE),
      restrictions:        array(object(heading: STRING, values: STRINGS)),
      mutual_exclusions:   array(PREREQUISITE),
      college:             nullable(STRING),
      division:            nullable(STRING),
      department:          nullable(STRING),
      levels:              STRINGS,
      grading_modes:       STRINGS,
      fees:                array(object(level: nullable(STRING), description: nullable(STRING), amount_cents: INTEGER)),
      learning_objectives: nullable(STRING),
      unlocks:             array(COURSE_SUMMARY),
      details_term_uid:    nullable(INTEGER),
      details_fetched_at:  nullable(DATE_TIME),
      sections:            array(SECTION)
    ).freeze
    COURSE = object(COURSE_PROPERTIES, optional: %i[sections]).freeze

    # Catalog::ProgramSerializer.summary.
    PROGRAM_SUMMARY_PROPERTIES = {
      slug:           STRING,
      name:           STRING,
      kind:           { type: "string", enum: DegreeProgram::KINDS.values },
      level:          { type: "string", enum: DegreeProgram::LEVELS.values },
      school:         nullable(STRING),
      department:     nullable(STRING),
      catalog_year:   STRING,
      total_credits:  nullable(INTEGER),
      parent_program: nullable(STRING),
      catalog_url:    nullable(STRING),
      listed:         BOOLEAN
    }.freeze
    PROGRAM_SUMMARY = object(PROGRAM_SUMMARY_PROPERTIES).freeze

    # A course that a program names, with the title of that catalog year.
    PROGRAM_COURSE = object(code: STRING, title: nullable(STRING)).freeze

    # Catalog::ProgramSerializer.
    PROGRAM = object(
      PROGRAM_SUMMARY_PROPERTIES.merge(
        description:    nullable(STRING),
        needs_review:   BOOLEAN,
        source:         STRING,
        plans:          array(
          object(
            name:          STRING,
            years:         INTEGER,
            accelerated:   BOOLEAN,
            total_credits: nullable(INTEGER),
            terms:         array(
              object(
                year:   INTEGER,
                season: STRING,
                items:  array(
                  object(
                    kind:          { type: "string", enum: ProgramPlanItem::KINDS.values },
                    code:          nullable(STRING),
                    title:         nullable(STRING),
                    min_credits:   nullable(INTEGER),
                    max_credits:   nullable(INTEGER),
                    footnote:      nullable(STRING),
                    options:       array(PROGRAM_COURSE),
                    elective_list: nullable(STRING)
                  )
                )
              )
            )
          )
        ),
        elective_lists: array(
          object(
            name:          STRING,
            heading:       nullable(STRING),
            plan:          nullable(STRING),
            min_courses:   nullable(INTEGER),
            min_credits:   nullable(INTEGER),
            notes:         nullable(STRING),
            subject_codes: STRINGS,
            any_course:    BOOLEAN,
            courses:       array(object(code: STRING, title: nullable(STRING), requires_approval: BOOLEAN))
          )
        ),
        hss_requirement: nullable(
          object(
            min_credits: nullable(INTEGER),
            categories:  array(object(name: STRING, subject_codes: STRINGS, courses: STRINGS))
          )
        )
      )
    ).freeze

    # Catalog::TermElectiveListSerializer.
    TERM_ELECTIVE_LIST = object(
      school:     nullable(STRING),
      title:      nullable(STRING),
      url:        STRING,
      fetched_at: DATE_TIME,
      courses:    array(object(code: STRING, title: nullable(STRING), heading: nullable(STRING))),
      text:       nullable(STRING)
    ).freeze

    # Catalog::ReviewSerializer. get_instructor leaves out instructor.
    REVIEW_PROPERTIES = {
      pub_id:            STRING,
      instructor:        nullable(object(pub_id: STRING, name: STRING)),
      course_name:       nullable(STRING),
      comment:           nullable(STRING),
      clarity_rating:    nullable(INTEGER),
      difficulty_rating: nullable(INTEGER),
      would_take_again:  nullable(BOOLEAN),
      sentiment:         { type: "string", enum: %w[positive neutral negative] },
      tags:              STRINGS,
      thumbs_up:         nullable(INTEGER),
      thumbs_down:       nullable(INTEGER),
      rated_on:          nullable(DATE),
      source:            STRING
    }.freeze
    REVIEW = object(REVIEW_PROPERTIES).freeze

    # Catalog::InstructorDetailSerializer. sections is there only with a term.
    INSTRUCTOR_DETAIL_PROPERTIES = INSTRUCTOR[:properties].merge(
      rating_distribution: nullable(object(%w[1 2 3 4 5].to_h { |score| [ score.to_sym, nullable(INTEGER) ] })),
      rmp_tags:            array(object(name: STRING, count: nullable(INTEGER))),
      recent_reviews:      array(object(REVIEW_PROPERTIES, optional: %i[instructor])),
      review_count:        INTEGER,
      reviews_source:      STRING,
      sections:            array(SECTION)
    ).freeze
    INSTRUCTOR_DETAIL = object(INSTRUCTOR_DETAIL_PROPERTIES, optional: %i[sections]).freeze

    # A weekly meeting of one of the user's courses (MeetingTimeSerializer,
    # without calendar_config). Each day key is true on the day it meets.
    MY_MEETING_TIME = object(
      id:                 STRING,
      day_of_week:        nullable(STRING),
      begin_time:         nullable(TIME),
      end_time:           nullable(TIME),
      begin_time_display: nullable(STRING),
      end_time_display:   nullable(STRING),
      building_room:      nullable(STRING),
      start_date: DATE_TIME,
      end_date:   DATE_TIME,
      effective_end_date: DATE,
      excluded_dates:     array(DATE),
      location:   object(
        building: nullable(object(pub_id: STRING, name: STRING, abbreviation: STRING)),
        rooms:    STRINGS
      ),
      **Course::MeetingTime.day_of_weeks.keys.to_h { |day| [ day.to_sym, BOOLEAN ] }
    ).freeze

    # One of the user's courses (Courses::ProcessedEventsBuilder).
    # my_course_history leaves out term, because the course is under its term.
    MY_COURSE_PROPERTIES = {
      crn:           INTEGER,
      title:         STRING,
      course_number: INTEGER,
      schedule_type: STRING,
      prefix:        STRING,
      term:          object(pub_id: STRING, uid: INTEGER, season: STRING, year: INTEGER),
      professor:     nullable(
        object(pub_id: STRING, first_name: STRING, last_name: STRING, email: STRING, rmp_id: nullable(STRING))
      ),
      meeting_times: array(MY_MEETING_TIME)
    }.freeze
    MY_COURSE = object(MY_COURSE_PROPERTIES).freeze
    MY_COURSE_IN_TERM = object(MY_COURSE_PROPERTIES, optional: %i[term]).freeze

    # Courses::HistoryBuilder.
    COURSE_HISTORY = object(
      terms: array(
        object(
          uid:     INTEGER,
          pub_id:  STRING,
          name:    STRING,
          season:  STRING,
          year:    INTEGER,
          courses: array(MY_COURSE_IN_TERM)
        )
      )
    ).freeze

    # BusyBlocksSerializer.
    BUSY_TIMES_PROPERTIES = {
      time_zone:  STRING,
      start_date: DATE,
      end_date:   DATE,
      busy:       array(object(date: DATE, weekday: STRING, start: BUSY_TIME, end: BUSY_TIME))
    }.freeze

    # FriendSerializer, as list_friends and friend_busy_times send it.
    FRIEND = object(id: STRING, name: STRING).freeze

    # EnrolledFinalExamSerializer.
    FINAL_EXAM = object(
      id:            STRING,
      course:        STRING,
      crn:           nullable(INTEGER),
      date:          DATE,
      start_time:    nullable(TIME),
      end_time:      nullable(TIME),
      location:      nullable(STRING),
      location_name: nullable(STRING)
    ).freeze

    # StudentProgramSerializer.
    STUDENT_PROGRAM = object(
      id:                STRING,
      role:              { type: "string", enum: StudentProgram::ROLES.values },
      status:            { type: "string", enum: StudentProgram::STATUSES.values },
      code:              nullable(STRING),
      name:              STRING,
      degree:            nullable(STRING),
      college:           nullable(STRING),
      department:        nullable(STRING),
      concentration:     nullable(STRING),
      study_path:        nullable(STRING),
      catalog_term:      nullable(STRING),
      catalog_term_code: nullable(STRING),
      catalog_year:      nullable(STRING),
      program:           nullable(STRING),
      pathway:           nullable(STRING),
      matched:           nullable(BOOLEAN),
      source:            { type: "string", enum: StudentProgram::SOURCES.values },
      ended_at:          nullable(DATE_TIME),
      plan:              nullable(STRING),
      plan_source:       nullable({ type: "string", enum: [ *AcademicProfiles::ProgramTimeline::PLAN_SOURCES, nil ] }),
      plans:             STRINGS,
      start_term:        nullable(STRING),
      start_term_source: nullable({ type: "string", enum: [ "catalog_term", "admit_term", nil ] })
    ).freeze

    # ProgramPathwaySerializer.
    PROGRAM_PATHWAY = object(
      id:                 STRING,
      name:               STRING,
      kind:               { type: "string", enum: ProgramPathway::KINDS.values },
      max_shared_courses: nullable(INTEGER),
      max_shared_credits: nullable(INTEGER),
      steps:              array(object(program: STRING, plan_years: nullable(INTEGER)))
    ).freeze

    # StudentProgramsSerializer.
    STUDENT_PROGRAMS_PROPERTIES = {
      level:                nullable(STRING),
      class_standing:       nullable(STRING),
      admit_term:           nullable(STRING),
      leopardweb_synced_at: nullable(DATE_TIME),
      programs:             array(STUDENT_PROGRAM),
      planned_programs:     array(STUDENT_PROGRAM),
      planned_pathways:     array(PROGRAM_PATHWAY),
      ended_programs:       array(STUDENT_PROGRAM)
    }.freeze

    # AcademicProfiles::DegreeProgress. A plan row has the plan keys, and a
    # program with no plan (a minor) has one elective_list row for each list.
    PROGRESS_STATUS = { type: "string", enum: %w[done in_progress registered open] }.freeze
    # The catalog details of a course (AcademicProfiles::CourseDetails, #989).
    # Each is null when CatalogCourse does not know the course.
    COURSE_DETAILS = {
      description:       nullable(STRING),
      credit_hours:      nullable(INTEGER),
      typically_offered: nullable(STRINGS)
    }.freeze
    # The elective list of a plan row, or null for a row with no list.
    PROGRESS_LIST = nullable(
      object(heading: nullable(STRING), notes: nullable(STRING), min_courses: nullable(INTEGER),
             min_credits: nullable(INTEGER), subject_codes: STRINGS)
    ).freeze
    # Why a row of the estimate is not in its plan term (#1011).
    ESTIMATE_MOVES = %w[transfer taken optional behind prerequisite offered co_op load].freeze
    DEGREE_REQUIREMENT = object(
      {
        year:          INTEGER,
        season:        STRING,
        kind:          { type: "string", enum: [ *ProgramPlanItem::KINDS.values, "elective_list" ] },
        code:          nullable(STRING),
        label:         nullable(STRING),
        options:       STRINGS,
        elective_list: nullable(STRING),
        hss_category:  nullable(STRING),
        min_courses:   nullable(INTEGER),
        min_credits:   nullable(INTEGER),
        checkable:     BOOLEAN,
        status:        PROGRESS_STATUS,
        course:        nullable(STRING),
        term:          nullable(STRING),
        # true when an AP, test, or transfer credit fills the row (#1020).
        transfer:      BOOLEAN,
        courses:       STRINGS,
        # The real term of the plan semester (#990), or null.
        planned_term:     nullable(STRING),
        planned_term_uid: nullable(INTEGER),
        behind:           BOOLEAN,
        # The estimate from the student's history (#1011): only on the rows
        # of an active program with a start term and a plan of study.
        expected_term:     nullable(STRING),
        expected_term_uid: nullable(INTEGER),
        moved:             { type: %w[string null], enum: [ *ESTIMATE_MOVES, nil ] },
        # A course row: the details of its course.
        title:         nullable(STRING),
        **COURSE_DETAILS,
        # A plan row: its elective list. A slot or a choice: the course that
        # fills it.
        list:          PROGRESS_LIST,
        filled_course: nullable(object(code: STRING, title: nullable(STRING), **COURSE_DETAILS))
      },
      optional: %i[year season code label options hss_category min_courses min_credits course term transfer courses
                   title description credit_hours typically_offered list filled_course expected_term expected_term_uid moved]
    ).freeze
    # The humanities and social science requirement of a major.
    HSS_REQUIREMENT = nullable(
      object(
        min_credits: nullable(INTEGER),
        credits:     INTEGER,
        categories:  array(
          object(name: STRING, checkable: BOOLEAN, status: PROGRESS_STATUS, course: nullable(STRING),
                 hint: nullable(object(subject_codes: STRINGS, courses: STRINGS)))
        ),
        # #991: english.credits plus the credits of courses is credits.
        english:     object(credits: INTEGER, courses: STRINGS),
        courses:     array(
          object(code: STRING, title: STRING, credits: nullable(INTEGER), status: { type: "string", enum: %w[done in_progress registered] },
                 category: nullable(STRING))
        ),
        open_slots:  array(
          object(label: nullable(STRING), planned_term: nullable(STRING), planned_term_uid: nullable(INTEGER),
                 hss_category: nullable(STRING))
        )
      )
    ).freeze
    # One term of the timeline of a program (#990). With the estimate
    # (#1011), each term that has a row, with its basis. year is null for a
    # term before plan year 1.
    PLAN_SEMESTER = object(
      {
        term:      STRING,
        uid:       INTEGER,
        year:      nullable(INTEGER),
        season:    STRING,
        when:      { type: %w[string null], enum: [ "past", "current", "registering", "future", nil ] },
        estimated: BOOLEAN,
        co_op:     BOOLEAN,
        basis:     { type: "string", enum: %w[taken plan estimate] }
      },
      optional: %i[basis]
    ).freeze
    # One elective list of a program with no plan of study, with its courses
    # (AcademicProfiles::ProgramOverlap, #992).
    PROGRAM_LIST = object(
      name:        STRING,
      min_courses: nullable(INTEGER),
      min_credits: nullable(INTEGER),
      notes:       nullable(STRING),
      checkable:   BOOLEAN,
      courses:     array(
        object(
          code:       STRING,
          title:      nullable(STRING),
          status:     PROGRESS_STATUS,
          term:       nullable(STRING),
          major_term: nullable(STRING)
        )
      )
    ).freeze
    DEGREE_PROGRESS = object(
      programs:    array(
        object(
          program:      STRING,
          status:       { type: %w[string null], enum: [ "active", "planned", nil ] },
          name:         STRING,
          catalog_year: STRING,
          needs_review: BOOLEAN,
          plan:         nullable(STRING),
          plans:        STRINGS,
          counts:       object(done: INTEGER, in_progress: INTEGER, registered: INTEGER, open: INTEGER),
          summary:      object(
            total_credits: nullable(INTEGER),
            school:        nullable(STRING),
            department:    nullable(STRING),
            credits:       object(
              earned:      INTEGER,
              in_progress: INTEGER,
              registered:  INTEGER,
              not_counted: object(earned: INTEGER, in_progress: INTEGER, registered: INTEGER, courses: STRINGS)
            ),
            co_ops:        object(required: INTEGER, done: INTEGER)
          ),
          requirements: array(DEGREE_REQUIREMENT),
          open:         array(
            object(
              { code: nullable(STRING), label: nullable(STRING), options: STRINGS, elective_list: nullable(STRING),
                status: PROGRESS_STATUS },
              optional: %i[code label options]
            )
          ),
          hss:          HSS_REQUIREMENT,
          # The plan against real terms (#990). Empty and null without a
          # start term or a plan of study.
          start_term:   nullable(STRING),
          # With the estimate (#1011), term is the estimate and plan_end
          # is the end of the plan.
          expected_end: nullable(object({ term: STRING, estimated: BOOLEAN, plan_end: nullable(STRING) }, optional: %i[plan_end])),
          timeline:     array(PLAN_SEMESTER),
          # The same values as summary (#992).
          total_credits: nullable(INTEGER),
          school:        nullable(STRING),
          # The elective lists of a program with no plan of study (#992).
          # Empty for a program with a plan.
          lists:        array(PROGRAM_LIST),
          # Only for a planned program (#992). slots, unplaced, and
          # expected_end_with_minor: where the extra courses fit in the plans
          # of the active programs (#998).
          overlap:      object(
            shared:                  INTEGER,
            extra:                   INTEGER,
            slots:                   array(
              object(label: nullable(STRING), planned_term: nullable(STRING), planned_term_uid: nullable(INTEGER),
                     courses: STRINGS)
            ),
            unplaced:                INTEGER,
            expected_end_with_minor: nullable(object(term: STRING, estimated: BOOLEAN))
          ),
          optional:     %i[overlap]
        )
      ),
      # A transfer credit (#1020) has transfer true, its source, and no
      # term or CRN.
      courses:     array(
        object(
          code:     STRING,
          title:    STRING,
          term:     nullable(STRING),
          term_uid: nullable(INTEGER),
          crn:      nullable(INTEGER),
          credits:  nullable(INTEGER),
          status:   { type: "string", enum: %w[done in_progress registered not_passed] },
          outcome:  { type: %w[string null], enum: [ *CourseOutcome::OUTCOMES.values, nil ] },
          transfer: BOOLEAN,
          source:   { type: %w[string null], enum: [ *TransferCredit::SOURCES.values, nil ] }
        )
      ),
      assumptions: STRINGS
    ).freeze

    # AcademicProfiles::NextTermCourses.
    PREREQUISITE_STATUS = { type: %w[string null], enum: [ "met", "not_met", "unknown", nil ] }.freeze
    # AcademicProfiles::ElectiveCandidates (#993).
    NEXT_TERM_CANDIDATE = object(
      code:            STRING,
      title:           nullable(STRING),
      credits:         nullable(INTEGER),
      hss_category:    nullable(STRING),
      prerequisites:   PREREQUISITE_STATUS,
      missing:         STRINGS,
      missing_in_plan: STRINGS,
      open_seats:      nullable(BOOLEAN)
    ).freeze
    NEXT_TERM_ROW = object(
      {
        year:          INTEGER,
        season:        STRING,
        kind:          { type: "string", enum: ProgramPlanItem::KINDS.values },
        code:          nullable(STRING),
        label:         nullable(STRING),
        elective_list: nullable(STRING),
        list:          PROGRESS_LIST,
        hss_category:  nullable(STRING),
        courses:       array(
          object(
            code:            STRING,
            title:           nullable(STRING),
            offered:         nullable(BOOLEAN),
            prerequisites:   PREREQUISITE_STATUS,
            missing:         STRINGS,
            missing_in_plan: STRINGS,
            **COURSE_DETAILS
          )
        ),
        # Only with include_candidates, and only on an elective slot or a
        # choice (#993).
        candidates:    array(NEXT_TERM_CANDIDATE)
      },
      optional: %i[candidates]
    ).freeze
    NEXT_TERM_COURSES = object(
      {
        term:        object(uid: nullable(INTEGER), name: nullable(STRING)),
        # Only with assume or assume_plans (#996).
        assumed:     object(courses: STRINGS, from_plans: INTEGERS),
        sections:    BOOLEAN,
        programs:    array(
          object(
            program:    STRING,
            name:       STRING,
            plan:       STRING,
            start_term: nullable(STRING),
            semester:   nullable(object(year: INTEGER, season: STRING)),
            planned:    array(NEXT_TERM_ROW),
            behind:     array(NEXT_TERM_ROW),
            # The courses of the term the student registered for (#1019).
            registered: array(object(code: STRING, title: nullable(STRING), crns: INTEGERS))
          )
        ),
        assumptions: STRINGS
      },
      optional: %i[assumed]
    ).freeze

    # UniversityCalendarEventSerializer.
    UNIVERSITY_EVENT = object(
      id:               STRING,
      summary:          STRING,
      description:      nullable(STRING),
      location:         nullable(STRING),
      start_time:       DATE_TIME,
      end_time:         DATE_TIME,
      all_day:          BOOLEAN,
      category:         nullable(STRING),
      organization:     nullable(STRING),
      academic_term:    nullable(STRING),
      term_id:          nullable(STRING),
      excludes_classes: BOOLEAN,
      formatted_date:   STRING,
      created_at:       DATE_TIME,
      updated_at:       DATE_TIME
    ).freeze

    # A stored reminder. The stored form has string times; the setting tools
    # take numbers.
    REMINDER = object(
      time:   { type: %w[string number] },
      type:   STRING,
      method: STRING
    ).freeze

    # EventPreferenceSerializer: the settings of one level. A nil field
    # leaves the level below in charge.
    SETTINGS_PROPERTIES = {
      title_template:       nullable(STRING),
      description_template: nullable(STRING),
      location_template:    nullable(STRING),
      reminder_settings:    nullable(array(REMINDER)),
      color_id:             nullable(STRING),
      visibility:           nullable(STRING)
    }.freeze
    SETTINGS = object(SETTINGS_PROPERTIES).freeze

    # CalendarPreferenceSerializer.
    CALENDAR_SETTINGS = object(SETTINGS_PROPERTIES.merge(scope: STRING, event_type: nullable(STRING))).freeze

    # Preferences::Resolver#resolve_with_sources: the value that applies to
    # each field, and the level it comes from.
    RESOLVED_SETTINGS = object(SETTINGS_PROPERTIES).freeze
    SETTING_SOURCES = object(Preferences::Resolver::PREFERENCE_FIELDS.to_h { |field| [ field, nullable(STRING) ] }).freeze

    # Preferences::Preview.
    PREVIEW = object(title: nullable(STRING), description: nullable(STRING), location: nullable(STRING)).freeze

    # unchanged: the student did not confirm the change (McpTools::Confirmation).
    SAVE_RESULT = { type: "string", enum: %w[saved deleted unchanged] }.freeze

    # The result of a write tool when the student declined or cancelled the
    # confirmation. Nothing changed.
    NOT_CHANGED = object(reason: { type: "string", enum: %w[declined cancelled] }, message: STRING).freeze
  end
end
