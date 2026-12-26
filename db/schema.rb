# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_26_190100) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pg_stat_statements"
  enable_extension "pg_trgm"
  enable_extension "vector"

  create_table "academic_profiles", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "level"
    t.string "class_standing"
    t.string "admit_type"
    t.integer "admit_term_uid"
    t.string "leopardweb_profile_digest"
    t.string "leopardweb_programs_digest"
    t.datetime "leopardweb_synced_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_academic_profiles_on_user_id", unique: true
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "audits1984_audits", force: :cascade do |t|
    t.integer "status", default: 0, null: false
    t.text "notes"
    t.bigint "session_id", null: false
    t.bigint "auditor_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["auditor_id"], name: "index_audits1984_audits_on_auditor_id"
    t.index ["session_id"], name: "index_audits1984_audits_on_session_id"
  end

  create_table "blazer_audits", force: :cascade do |t|
    t.datetime "created_at"
    t.string "data_source"
    t.bigint "query_id"
    t.text "statement"
    t.bigint "user_id"
    t.index ["query_id"], name: "index_blazer_audits_on_query_id"
    t.index ["user_id"], name: "index_blazer_audits_on_user_id"
  end

  create_table "blazer_checks", force: :cascade do |t|
    t.string "check_type"
    t.datetime "created_at", null: false
    t.bigint "creator_id"
    t.text "emails"
    t.datetime "last_run_at"
    t.text "message"
    t.bigint "query_id"
    t.string "schedule"
    t.text "slack_channels"
    t.string "state"
    t.datetime "updated_at", null: false
    t.index ["creator_id"], name: "index_blazer_checks_on_creator_id"
    t.index ["query_id"], name: "index_blazer_checks_on_query_id"
  end

  create_table "blazer_dashboard_queries", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "dashboard_id"
    t.integer "position"
    t.bigint "query_id"
    t.datetime "updated_at", null: false
    t.index ["dashboard_id"], name: "index_blazer_dashboard_queries_on_dashboard_id"
    t.index ["query_id"], name: "index_blazer_dashboard_queries_on_query_id"
  end

  create_table "blazer_dashboards", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "creator_id"
    t.string "name"
    t.datetime "updated_at", null: false
    t.index ["creator_id"], name: "index_blazer_dashboards_on_creator_id"
  end

  create_table "blazer_queries", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "creator_id"
    t.string "data_source"
    t.text "description"
    t.string "name"
    t.text "statement"
    t.string "status"
    t.datetime "updated_at", null: false
    t.index ["creator_id"], name: "index_blazer_queries_on_creator_id"
  end

  create_table "buildings", force: :cascade do |t|
    t.string "abbreviation", null: false
    t.datetime "created_at", null: false
    t.string "formal_name"
    t.string "name", null: false
    t.integer "twenty_five_live_id"
    t.datetime "updated_at", null: false
    t.datetime "twenty_five_live_checked_at"
    t.index ["abbreviation"], name: "index_buildings_on_abbreviation", unique: true
    t.index ["name"], name: "index_buildings_on_name", unique: true
    t.index ["twenty_five_live_id"], name: "index_buildings_on_twenty_five_live_id", unique: true
    t.check_constraint "length(TRIM(BOTH FROM abbreviation)) > 0 AND length(TRIM(BOTH FROM name)) > 0", name: "buildings_abbreviation_and_name_not_blank"
  end

  create_table "calendar_events", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "end_time"
    t.string "event_data_hash"
    t.bigint "final_exam_id"
    t.bigint "calendar_id", null: false
    t.string "external_event_id", null: false
    t.datetime "last_synced_at"
    t.string "location"
    t.bigint "meeting_time_id"
    t.text "recurrence"
    t.datetime "start_time"
    t.string "summary"
    t.bigint "university_calendar_event_id"
    t.datetime "updated_at", null: false
    t.jsonb "user_edited_fields"
    t.string "external_ical_uid"
    t.bigint "friend_meeting_id"
    t.index ["calendar_id", "final_exam_id"], name: "idx_calendar_events_unique_final_exam", unique: true, where: "(final_exam_id IS NOT NULL)"
    t.index ["calendar_id", "friend_meeting_id"], name: "idx_calendar_events_unique_friend_meeting", unique: true, where: "(friend_meeting_id IS NOT NULL)"
    t.index ["calendar_id", "meeting_time_id"], name: "idx_calendar_events_on_calendar_id_meeting_time_id"
    t.index ["calendar_id", "meeting_time_id"], name: "idx_calendar_events_unique_meeting_time", unique: true, where: "(meeting_time_id IS NOT NULL)"
    t.index ["calendar_id", "university_calendar_event_id"], name: "idx_calendar_events_unique_university", unique: true, where: "(university_calendar_event_id IS NOT NULL)"
    t.index ["external_event_id"], name: "index_calendar_events_on_external_event_id"
    t.index ["external_ical_uid"], name: "index_calendar_events_on_external_ical_uid"
    t.index ["final_exam_id"], name: "index_calendar_events_on_final_exam_id"
    t.index ["friend_meeting_id"], name: "index_calendar_events_on_friend_meeting_id"
    t.index ["last_synced_at"], name: "index_calendar_events_on_last_synced_at"
    t.index ["meeting_time_id"], name: "index_calendar_events_on_meeting_time_id"
    t.index ["university_calendar_event_id"], name: "index_calendar_events_on_university_calendar_event_id"
  end

  create_table "calendar_preferences", force: :cascade do |t|
    t.string "color_id"
    t.datetime "created_at", null: false
    t.text "description_template"
    t.string "event_type"
    t.text "location_template"
    t.jsonb "reminder_settings"
    t.integer "scope", null: false
    t.text "title_template"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.string "visibility"
    t.index ["user_id", "scope", "event_type"], name: "index_calendar_prefs_on_user_scope_type", unique: true
    t.index ["user_id"], name: "index_calendar_prefs_one_global_per_user", unique: true, where: "(scope = 0)"
  end

  create_table "calendars", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.string "external_calendar_id", null: false
    t.datetime "last_synced_at"
    t.bigint "oauth_credential_id", null: false
    t.string "summary"
    t.string "time_zone"
    t.datetime "updated_at", null: false
    t.string "provider", default: "google", null: false
    t.string "placement", default: "separate", null: false
    t.index ["last_synced_at"], name: "index_calendars_on_last_synced_at"
    t.index ["oauth_credential_id"], name: "index_calendars_on_oauth_credential_id_unique", unique: true
    t.index ["provider", "external_calendar_id"], name: "index_calendars_on_provider_and_external_calendar_id", unique: true
  end

  create_table "catalog_courses", force: :cascade do |t|
    t.string "subject_code", null: false
    t.integer "course_number", null: false
    t.string "title"
    t.text "description"
    t.integer "credit_hours"
    t.string "typically_offered", default: [], null: false, array: true
    t.jsonb "prerequisites"
    t.jsonb "corequisites", default: [], null: false
    t.jsonb "restrictions", default: [], null: false
    t.bigint "source_term_id"
    t.datetime "details_fetched_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "college"
    t.string "division"
    t.string "department"
    t.string "levels", default: [], null: false, array: true
    t.string "grading_modes", default: [], null: false, array: true
    t.text "learning_objectives"
    t.jsonb "mutual_exclusions", default: [], null: false
    t.jsonb "fees", default: [], null: false
    t.vector "embedding", limit: 1536
    t.string "embedding_digest", limit: 64
    t.index ["embedding"], name: "index_catalog_courses_on_embedding", opclass: :vector_cosine_ops, using: :hnsw
    t.index ["source_term_id"], name: "index_catalog_courses_on_source_term_id"
    t.index ["subject_code", "course_number"], name: "index_catalog_courses_on_subject_code_and_course_number", unique: true
  end

  create_table "catalog_year_courses", force: :cascade do |t|
    t.bigint "catalog_year_id", null: false
    t.string "subject_code", null: false
    t.integer "course_number", null: false
    t.bigint "catalog_course_id"
    t.string "title"
    t.text "description"
    t.integer "min_credits"
    t.integer "max_credits"
    t.text "prerequisite_text"
    t.string "typically_offered", default: [], null: false, array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["catalog_course_id"], name: "index_catalog_year_courses_on_catalog_course_id"
    t.index ["catalog_year_id", "subject_code", "course_number"], name: "idx_catalog_year_courses_unique", unique: true
    t.index ["subject_code", "course_number"], name: "index_catalog_year_courses_on_subject_code_and_course_number"
  end

  create_table "catalog_years", force: :cascade do |t|
    t.integer "start_year", null: false
    t.string "source", default: "html", null: false
    t.string "status", default: "pending", null: false
    t.string "base_url"
    t.datetime "imported_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["start_year"], name: "index_catalog_years_on_start_year", unique: true
    t.check_constraint "start_year >= 2010", name: "catalog_years_start_year_plausible"
  end

  create_table "console1984_commands", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "sensitive_access_id"
    t.bigint "session_id", null: false
    t.text "statements"
    t.datetime "updated_at", null: false
    t.index ["sensitive_access_id"], name: "index_console1984_commands_on_sensitive_access_id"
    t.index ["session_id", "created_at", "sensitive_access_id"], name: "on_session_and_sensitive_chronologically"
  end

  create_table "console1984_sensitive_accesses", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "justification"
    t.bigint "session_id", null: false
    t.datetime "updated_at", null: false
    t.index ["session_id"], name: "index_console1984_sensitive_accesses_on_session_id"
  end

  create_table "console1984_sessions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "reason"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["created_at"], name: "index_console1984_sessions_on_created_at"
    t.index ["user_id", "created_at"], name: "index_console1984_sessions_on_user_id_and_created_at"
  end

  create_table "console1984_users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "username", null: false
    t.index ["username"], name: "index_console1984_users_on_username"
  end

  create_table "course_code_aliases", force: :cascade do |t|
    t.string "from_subject_code", null: false
    t.integer "from_course_number", null: false
    t.string "to_subject_code", null: false
    t.integer "to_course_number", null: false
    t.string "source", null: false
    t.datetime "reviewed_at"
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["from_subject_code", "from_course_number", "to_subject_code", "to_course_number"], name: "idx_course_code_aliases_unique", unique: true
    t.index ["to_subject_code", "to_course_number"], name: "idx_on_to_subject_code_to_course_number_49e737555f"
  end

  create_table "course_meeting_time_rooms", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "meeting_time_id", null: false
    t.bigint "room_id", null: false
    t.datetime "updated_at", null: false
    t.index ["meeting_time_id", "room_id"], name: "index_course_meeting_time_rooms_on_meeting_time_id_and_room_id", unique: true
    t.index ["room_id"], name: "index_course_meeting_time_rooms_on_room_id"
  end

  create_table "course_meeting_times", force: :cascade do |t|
    t.integer "begin_time", null: false
    t.bigint "course_id", null: false
    t.datetime "created_at", null: false
    t.integer "day_of_week", null: false
    t.datetime "end_date", null: false
    t.integer "end_time", null: false
    t.integer "hours_week"
    t.integer "meeting_schedule_type", null: false
    t.integer "meeting_type", null: false
    t.datetime "start_date", null: false
    t.datetime "updated_at", null: false
    t.index ["course_id"], name: "index_course_meeting_times_on_course_id"
    t.index ["day_of_week"], name: "index_course_meeting_times_on_day_of_week"
    t.check_constraint "begin_time >= 0 AND begin_time <= 2359", name: "course_meeting_times_begin_time_range"
    t.check_constraint "day_of_week >= 0 AND day_of_week <= 6", name: "course_meeting_times_day_of_week_range"
    t.check_constraint "end_date >= start_date", name: "course_meeting_times_end_date_on_or_after_start_date"
    t.check_constraint "end_time >= 0 AND end_time <= 2359", name: "course_meeting_times_end_time_range"
    t.check_constraint "end_time >= begin_time", name: "course_meeting_times_end_after_begin"
    t.check_constraint "meeting_schedule_type = ANY (ARRAY[1, 2])", name: "course_meeting_times_schedule_type_valid"
    t.check_constraint "meeting_type = 1", name: "course_meeting_times_meeting_type_valid"
  end

  create_table "course_outcomes", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.integer "term_uid", null: false
    t.integer "crn", null: false
    t.string "outcome", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "term_uid", "crn"], name: "index_course_outcomes_on_user_id_and_term_uid_and_crn", unique: true
  end

  create_table "course_prerequisites", force: :cascade do |t|
    t.bigint "catalog_course_id", null: false
    t.bigint "required_catalog_course_id"
    t.string "required_subject_code", null: false
    t.integer "required_course_number", null: false
    t.string "min_grade"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["catalog_course_id"], name: "index_course_prerequisites_on_catalog_course_id"
    t.index ["required_catalog_course_id"], name: "index_course_prerequisites_on_required_catalog_course_id"
    t.index ["required_subject_code", "required_course_number"], name: "idx_on_required_subject_code_required_course_number_45b4b1b10c"
  end

  create_table "courses", force: :cascade do |t|
    t.integer "course_number", null: false
    t.datetime "created_at", null: false
    t.integer "credit_hours"
    t.integer "crn", null: false
    t.date "end_date", null: false
    t.string "grade_mode"
    t.boolean "is_section_linked", default: false, null: false
    t.string "link_identifier"
    t.datetime "links_fetched_at"
    t.string "schedule_type", null: false
    t.integer "seats_available"
    t.integer "seats_capacity"
    t.string "section_number", null: false
    t.date "start_date", null: false
    t.string "status", default: "active", null: false
    t.string "subject", null: false
    t.bigint "term_id", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.datetime "banner_synced_at"
    t.integer "waitlist_capacity"
    t.integer "waitlist_available"
    t.string "part_of_term"
    t.string "campus"
    t.string "cross_list_identifier"
    t.integer "cross_list_capacity"
    t.integer "cross_list_available"
    t.index "((course_number)::text) gin_trgm_ops", name: "index_courses_on_course_number_text_trgm", using: :gin
    t.index ["crn", "term_id"], name: "index_courses_on_crn_and_term_id", unique: true
    t.index ["status"], name: "index_courses_on_status"
    t.index ["subject"], name: "index_courses_on_subject_trgm", opclass: :gin_trgm_ops, using: :gin
    t.index ["term_id", "subject", "course_number", "link_identifier"], name: "index_courses_on_course_and_link_identifier"
    t.index ["title"], name: "index_courses_on_title_trgm", opclass: :gin_trgm_ops, using: :gin
    t.check_constraint "credit_hours IS NULL OR credit_hours > 0", name: "courses_credit_hours_positive"
    t.check_constraint "schedule_type::text = ANY (ARRAY['EXT'::character varying::text, 'HYB'::character varying::text, 'IND'::character varying::text, 'LAB'::character varying::text, 'LEC'::character varying::text, 'ONL'::character varying::text, 'ONB'::character varying::text, 'OLB'::character varying::text, 'OLC'::character varying::text, 'RLB'::character varying::text, 'RLC'::character varying::text, 'SAB'::character varying::text, 'SAD'::character varying::text])", name: "courses_schedule_type_valid"
    t.check_constraint "seats_available IS NULL OR seats_capacity IS NULL OR seats_available <= seats_capacity", name: "courses_seats_available_le_capacity"
    t.check_constraint "seats_capacity IS NULL OR seats_capacity >= 0", name: "courses_seats_capacity_non_negative"
    t.check_constraint "start_date IS NULL OR end_date IS NULL OR end_date >= start_date", name: "courses_end_date_on_or_after_start_date"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying::text, 'cancelled'::character varying::text])", name: "courses_status_valid"
  end

  create_table "courses_faculties", force: :cascade do |t|
    t.bigint "course_id", null: false
    t.bigint "faculty_id", null: false
    t.boolean "primary_indicator", default: false, null: false
    t.index ["course_id", "faculty_id"], name: "index_courses_faculties_on_course_id_and_faculty_id", unique: true
    t.index ["course_id", "primary_indicator"], name: "index_courses_faculties_on_course_id_and_primary"
    t.index ["faculty_id"], name: "index_courses_faculties_on_faculty_id"
  end

  create_table "degree_programs", force: :cascade do |t|
    t.string "slug", null: false
    t.string "name", null: false
    t.string "kind", null: false
    t.string "level", null: false
    t.bigint "parent_program_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["parent_program_id"], name: "index_degree_programs_on_parent_program_id"
    t.index ["slug"], name: "index_degree_programs_on_slug", unique: true
  end

  create_table "display_tokens", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.string "token_digest", null: false
    t.string "last4", null: false
    t.datetime "last_used_at"
    t.datetime "revoked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["token_digest"], name: "index_display_tokens_on_token_digest", unique: true
    t.index ["user_id"], name: "index_display_tokens_on_user_id"
  end

  create_table "elective_group_courses", force: :cascade do |t|
    t.bigint "elective_group_id", null: false
    t.string "subject_code", null: false
    t.integer "course_number", null: false
    t.bigint "catalog_course_id"
    t.boolean "requires_approval", default: false, null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["catalog_course_id"], name: "index_elective_group_courses_on_catalog_course_id"
    t.index ["elective_group_id", "subject_code", "course_number"], name: "idx_elective_group_courses_unique", unique: true
    t.index ["subject_code", "course_number"], name: "index_elective_group_courses_on_subject_code_and_course_number"
  end

  create_table "elective_groups", force: :cascade do |t|
    t.bigint "requirement_set_id", null: false
    t.bigint "program_plan_id"
    t.string "name", null: false
    t.text "heading"
    t.integer "min_courses"
    t.integer "min_credits"
    t.integer "position", default: 0, null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "subject_codes", default: [], null: false, array: true
    t.boolean "any_course", default: false, null: false
    t.index ["program_plan_id"], name: "index_elective_groups_on_program_plan_id"
    t.index ["requirement_set_id", "program_plan_id", "position"], name: "idx_elective_groups_unique", unique: true, nulls_not_distinct: true
  end

  create_table "enrollment_snapshots", force: :cascade do |t|
    t.integer "course_number"
    t.datetime "created_at", null: false
    t.integer "credit_hours"
    t.integer "crn", null: false
    t.jsonb "faculty_data", default: []
    t.string "schedule_type"
    t.string "section_number"
    t.datetime "snapshot_created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.string "snapshot_reason"
    t.string "subject"
    t.bigint "term_id", null: false
    t.string "title"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["crn"], name: "index_enrollment_snapshots_on_crn"
    t.index ["snapshot_created_at"], name: "index_enrollment_snapshots_on_snapshot_created_at"
    t.index ["term_id"], name: "index_enrollment_snapshots_on_term_id"
    t.index ["user_id", "term_id", "crn"], name: "idx_enrollment_snapshots_unique", unique: true
  end

  create_table "enrollments", force: :cascade do |t|
    t.bigint "course_id", null: false
    t.datetime "created_at", null: false
    t.bigint "term_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["course_id"], name: "index_enrollments_on_course_id"
    t.index ["term_id"], name: "index_enrollments_on_term_id"
    t.index ["user_id", "course_id", "term_id"], name: "index_enrollments_on_user_class_term", unique: true
  end

  create_table "event_preferences", force: :cascade do |t|
    t.string "color_id"
    t.datetime "created_at", null: false
    t.text "description_template"
    t.text "location_template"
    t.bigint "preferenceable_id", null: false
    t.string "preferenceable_type", null: false
    t.jsonb "reminder_settings"
    t.text "title_template"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.string "visibility"
    t.index ["preferenceable_type", "preferenceable_id"], name: "index_event_preferences_on_preferenceable"
    t.index ["user_id", "preferenceable_type", "preferenceable_id"], name: "index_event_prefs_on_user_and_preferenceable", unique: true
  end

  create_table "faculties", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "department"
    t.datetime "directory_last_synced_at"
    t.jsonb "directory_raw_data"
    t.string "display_name"
    t.string "email", null: false
    t.string "employee_type"
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "middle_name"
    t.string "office_location"
    t.string "phone"
    t.string "photo_url"
    t.string "rmp_id"
    t.jsonb "rmp_raw_data"
    t.string "school"
    t.string "title"
    t.datetime "updated_at", null: false
    t.vector "embedding", limit: 1536
    t.string "embedding_digest", limit: 64
    t.index "lower((email)::text)", name: "index_faculties_on_lower_email"
    t.index ["department"], name: "index_faculties_on_department"
    t.index ["directory_last_synced_at"], name: "index_faculties_on_directory_last_synced_at"
    t.index ["directory_raw_data"], name: "index_faculties_on_directory_raw_data", using: :gin
    t.index ["email"], name: "index_faculties_on_email", unique: true
    t.index ["embedding"], name: "index_faculties_on_embedding", opclass: :vector_cosine_ops, using: :hnsw
    t.index ["employee_type"], name: "index_faculties_on_employee_type"
    t.index ["rmp_id"], name: "index_faculties_on_rmp_id", unique: true
    t.index ["rmp_raw_data"], name: "index_faculties_on_rmp_raw_data", using: :gin
    t.index ["school"], name: "index_faculties_on_school"
  end

  create_table "final_exams", force: :cascade do |t|
    t.text "combined_crns"
    t.bigint "course_id"
    t.datetime "created_at", null: false
    t.integer "crn"
    t.integer "end_time", null: false
    t.date "exam_date", null: false
    t.string "location"
    t.text "notes"
    t.integer "start_time", null: false
    t.bigint "term_id", null: false
    t.datetime "updated_at", null: false
    t.index ["course_id"], name: "index_final_exams_on_course_id"
    t.index ["crn", "term_id"], name: "index_final_exams_on_crn_and_term_id", unique: true
    t.index ["term_id"], name: "index_final_exams_on_term_id"
  end

  create_table "finals_schedules", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "error_message"
    t.datetime "processed_at"
    t.jsonb "stats", default: {}
    t.integer "status", default: 0, null: false
    t.bigint "term_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "uploaded_by_id"
    t.index ["term_id", "created_at"], name: "index_finals_schedules_on_term_id_and_created_at"
    t.index ["uploaded_by_id"], name: "index_finals_schedules_on_uploaded_by_id"
  end

  create_table "flipper_features", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "key", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_flipper_features_on_key", unique: true
  end

  create_table "flipper_gates", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "feature_key", null: false
    t.string "key", null: false
    t.datetime "updated_at", null: false
    t.text "value"
    t.index ["feature_key", "key", "value"], name: "index_flipper_gates_on_feature_key_and_key_and_value", unique: true
  end

  create_table "friend_group_memberships", force: :cascade do |t|
    t.bigint "friend_group_id", null: false
    t.bigint "friendship_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "status", default: "active", null: false
    t.index ["friend_group_id", "friendship_id"], name: "index_friend_group_memberships_on_group_and_friendship", unique: true
    t.index ["friendship_id"], name: "index_friend_group_memberships_on_friendship_id"
  end

  create_table "friend_group_opt_outs", force: :cascade do |t|
    t.bigint "friend_group_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["friend_group_id", "user_id"], name: "index_friend_group_opt_outs_on_friend_group_id_and_user_id", unique: true
    t.index ["user_id"], name: "index_friend_group_opt_outs_on_user_id"
  end

  create_table "friend_groups", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "expires_at"
    t.boolean "shared", default: false, null: false
    t.string "color"
    t.index "user_id, lower((name)::text)", name: "index_friend_groups_on_user_id_and_lower_name", unique: true
    t.index ["expires_at"], name: "index_friend_groups_on_expires_at", where: "(expires_at IS NOT NULL)"
  end

  create_table "friend_meeting_attendees", force: :cascade do |t|
    t.bigint "friend_meeting_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["friend_meeting_id", "user_id"], name: "idx_friend_meeting_attendees_unique", unique: true
    t.index ["user_id"], name: "index_friend_meeting_attendees_on_user_id"
  end

  create_table "friend_meeting_publications", force: :cascade do |t|
    t.bigint "friend_meeting_id", null: false
    t.string "provider", null: false
    t.string "status", default: "queued", null: false
    t.boolean "sends_invitations", default: false, null: false
    t.datetime "invitations_sent_at"
    t.string "last_error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["friend_meeting_id", "provider"], name: "idx_friend_meeting_publications_unique", unique: true
  end

  create_table "friend_meetings", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "term_id"
    t.string "title", null: false
    t.string "location"
    t.datetime "start_time", null: false
    t.datetime "end_time", null: false
    t.string "frequency", default: "one_time", null: false
    t.date "repeat_until"
    t.boolean "invite_friends", default: false, null: false
    t.datetime "cancelled_at"
    t.string "idempotency_key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "guest_name"
    t.string "guest_email"
    t.integer "repeat_interval", default: 1, null: false
    t.string "repeat_days", default: [], null: false, array: true
    t.index ["term_id"], name: "index_friend_meetings_on_term_id"
    t.index ["user_id", "idempotency_key"], name: "idx_friend_meetings_unique_idempotency_key", unique: true, where: "(idempotency_key IS NOT NULL)"
    t.index ["user_id"], name: "index_friend_meetings_on_user_id"
  end

  create_table "friendships", force: :cascade do |t|
    t.bigint "addressee_id", null: false
    t.datetime "created_at", null: false
    t.bigint "requester_id", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.integer "requester_visibility", default: 0, null: false
    t.integer "addressee_visibility", default: 0, null: false
    t.datetime "expires_at"
    t.datetime "proposed_expires_at"
    t.boolean "proposed_permanent", default: false, null: false
    t.bigint "proposed_by_id"
    t.index "LEAST(requester_id, addressee_id), GREATEST(requester_id, addressee_id)", name: "index_friendships_on_unordered_pair", unique: true
    t.index ["addressee_id", "status"], name: "index_friendships_on_addressee_id_and_status"
    t.index ["expires_at"], name: "index_friendships_on_expires_at", where: "(expires_at IS NOT NULL)"
    t.index ["proposed_by_id"], name: "index_friendships_on_proposed_by_id"
    t.index ["requester_id", "addressee_id"], name: "index_friendships_on_requester_id_and_addressee_id", unique: true
    t.index ["requester_id", "status"], name: "index_friendships_on_requester_id_and_status"
    t.check_constraint "proposed_by_id IS NULL AND proposed_expires_at IS NULL AND proposed_permanent = false OR proposed_by_id IS NOT NULL AND (proposed_expires_at IS NULL) = proposed_permanent", name: "friendships_expiry_proposal_shape"
  end

  create_table "mcp_feedbacks", force: :cascade do |t|
    t.bigint "user_id"
    t.bigint "oauth_application_id"
    t.string "kind", null: false
    t.string "tool_name"
    t.text "description", null: false
    t.text "intent"
    t.string "fingerprint", null: false
    t.integer "github_issue_number"
    t.string "github_issue_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_mcp_feedbacks_on_created_at"
    t.index ["fingerprint"], name: "index_mcp_feedbacks_on_fingerprint"
    t.index ["oauth_application_id"], name: "index_mcp_feedbacks_on_oauth_application_id"
    t.index ["user_id"], name: "index_mcp_feedbacks_on_user_id"
  end

  create_table "mcp_tool_calls", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "oauth_application_id"
    t.string "tool_name", null: false
    t.string "status", null: false
    t.text "intent"
    t.string "arguments_digest"
    t.integer "duration_ms"
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.index ["expires_at"], name: "index_mcp_tool_calls_on_expires_at"
    t.index ["oauth_application_id"], name: "index_mcp_tool_calls_on_oauth_application_id"
    t.index ["tool_name", "created_at"], name: "index_mcp_tool_calls_on_tool_name_and_created_at"
    t.index ["user_id"], name: "index_mcp_tool_calls_on_user_id"
  end

  create_table "meeting_links", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "token_digest", null: false
    t.string "title"
    t.date "starts_on", null: false
    t.date "ends_on", null: false
    t.integer "duration_minutes", null: false
    t.datetime "expires_at", null: false
    t.datetime "used_at"
    t.datetime "revoked_at"
    t.bigint "friend_meeting_id"
    t.bigint "guest_user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["friend_meeting_id"], name: "index_meeting_links_on_friend_meeting_id"
    t.index ["guest_user_id"], name: "index_meeting_links_on_guest_user_id"
    t.index ["token_digest"], name: "index_meeting_links_on_token_digest", unique: true
    t.index ["user_id"], name: "index_meeting_links_on_user_id"
  end

  create_table "oauth_access_grants", force: :cascade do |t|
    t.bigint "resource_owner_id", null: false
    t.bigint "application_id", null: false
    t.string "token", null: false
    t.integer "expires_in", null: false
    t.text "redirect_uri", null: false
    t.string "scopes", default: "", null: false
    t.string "code_challenge"
    t.string "code_challenge_method"
    t.datetime "created_at", null: false
    t.datetime "revoked_at"
    t.index ["application_id"], name: "index_oauth_access_grants_on_application_id"
    t.index ["resource_owner_id"], name: "index_oauth_access_grants_on_resource_owner_id"
    t.index ["token"], name: "index_oauth_access_grants_on_token", unique: true
  end

  create_table "oauth_access_tokens", force: :cascade do |t|
    t.bigint "resource_owner_id"
    t.bigint "application_id", null: false
    t.string "token", null: false
    t.string "refresh_token"
    t.integer "expires_in"
    t.string "scopes"
    t.datetime "created_at", null: false
    t.datetime "revoked_at"
    t.string "previous_refresh_token", default: "", null: false
    t.index ["application_id"], name: "index_oauth_access_tokens_on_application_id"
    t.index ["refresh_token"], name: "index_oauth_access_tokens_on_refresh_token", unique: true
    t.index ["resource_owner_id"], name: "index_oauth_access_tokens_on_resource_owner_id"
    t.index ["token"], name: "index_oauth_access_tokens_on_token", unique: true
  end

  create_table "oauth_applications", force: :cascade do |t|
    t.string "name", null: false
    t.string "uid", null: false
    t.string "secret"
    t.text "redirect_uri", null: false
    t.string "scopes", default: "", null: false
    t.boolean "confidential", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "dynamic", default: false, null: false
    t.index ["uid"], name: "index_oauth_applications_on_uid", unique: true
  end

  create_table "oauth_credentials", force: :cascade do |t|
    t.string "access_token", null: false
    t.datetime "created_at", null: false
    t.string "email"
    t.jsonb "metadata"
    t.string "provider", null: false
    t.string "refresh_token"
    t.datetime "token_expires_at"
    t.string "uid", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["provider", "uid"], name: "index_oauth_credentials_on_provider_and_uid", unique: true
    t.index ["token_expires_at"], name: "index_oauth_credentials_on_token_expires_at"
    t.index ["user_id", "provider", "email"], name: "index_oauth_credentials_on_user_provider_email", unique: true
  end

  create_table "oauth_openid_requests", force: :cascade do |t|
    t.bigint "access_grant_id", null: false
    t.string "nonce", null: false
    t.index ["access_grant_id"], name: "index_oauth_openid_requests_on_access_grant_id"
  end

  create_table "passkey_handoffs", force: :cascade do |t|
    t.string "code_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.string "purpose", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.bigint "passkey_id"
    t.index ["code_digest"], name: "index_passkey_handoffs_on_code_digest", unique: true
    t.index ["expires_at"], name: "index_passkey_handoffs_on_expires_at"
    t.index ["passkey_id"], name: "index_passkey_handoffs_on_passkey_id"
    t.index ["user_id"], name: "index_passkey_handoffs_on_user_id"
  end

  create_table "passkeys", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "external_id", null: false
    t.datetime "last_used_at"
    t.string "nickname", null: false
    t.string "public_key", null: false
    t.bigint "sign_count", default: 0, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["external_id"], name: "index_passkeys_on_external_id", unique: true
    t.index ["user_id", "nickname"], name: "index_passkeys_on_user_id_and_nickname", unique: true
  end

  create_table "pghero_queries", force: :cascade do |t|
    t.text "query"
    t.index ["query"], name: "index_pghero_queries_on_query", using: :hash
  end

  create_table "pghero_query_stats", force: :cascade do |t|
    t.text "database"
    t.text "user"
    t.bigint "query_id"
    t.bigint "query_hash"
    t.float "total_time"
    t.bigint "calls"
    t.datetime "captured_at", precision: nil
    t.index ["database", "captured_at"], name: "index_pghero_query_stats_on_database_and_captured_at"
  end

  create_table "pghero_space_stats", force: :cascade do |t|
    t.text "database"
    t.text "schema"
    t.text "relation"
    t.bigint "size"
    t.datetime "captured_at", precision: nil
    t.index ["database", "captured_at"], name: "index_pghero_space_stats_on_database_and_captured_at"
  end

  create_table "program_pathway_steps", force: :cascade do |t|
    t.bigint "program_pathway_id", null: false
    t.bigint "degree_program_id", null: false
    t.integer "position", null: false
    t.integer "plan_years"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["degree_program_id"], name: "index_program_pathway_steps_on_degree_program_id"
    t.index ["program_pathway_id", "position"], name: "index_program_pathway_steps_on_program_pathway_id_and_position", unique: true
  end

  create_table "program_pathways", force: :cascade do |t|
    t.string "slug", null: false
    t.string "name", null: false
    t.string "kind", null: false
    t.integer "max_shared_courses"
    t.integer "max_shared_credits"
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_program_pathways_on_slug", unique: true
  end

  create_table "program_plan_items", force: :cascade do |t|
    t.bigint "program_plan_id", null: false
    t.integer "year_index", null: false
    t.string "season", null: false
    t.integer "position", null: false
    t.string "kind", null: false
    t.string "subject_code"
    t.integer "course_number"
    t.bigint "catalog_course_id"
    t.string "label"
    t.integer "min_credits"
    t.integer "max_credits"
    t.integer "lecture_hours"
    t.integer "lab_hours"
    t.bigint "elective_group_id"
    t.string "footnote"
    t.jsonb "options", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["catalog_course_id"], name: "index_program_plan_items_on_catalog_course_id"
    t.index ["elective_group_id"], name: "index_program_plan_items_on_elective_group_id"
    t.index ["program_plan_id", "position"], name: "index_program_plan_items_on_program_plan_id_and_position", unique: true
    t.index ["subject_code", "course_number"], name: "index_program_plan_items_on_subject_code_and_course_number"
    t.check_constraint "year_index >= 1", name: "program_plan_items_year_index_positive"
  end

  create_table "program_plans", force: :cascade do |t|
    t.bigint "requirement_set_id", null: false
    t.string "name", null: false
    t.integer "position", default: 0, null: false
    t.integer "years", null: false
    t.boolean "accelerated", default: false, null: false
    t.integer "total_credits"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["requirement_set_id", "position"], name: "index_program_plans_on_requirement_set_id_and_position", unique: true
    t.check_constraint "years >= 1 AND years <= 6", name: "program_plans_years_range"
  end

  create_table "rating_distributions", force: :cascade do |t|
    t.decimal "avg_difficulty", precision: 3, scale: 2
    t.decimal "avg_rating", precision: 3, scale: 2
    t.datetime "created_at", null: false
    t.bigint "faculty_id", null: false
    t.integer "num_ratings", default: 0
    t.integer "r1", default: 0
    t.integer "r2", default: 0
    t.integer "r3", default: 0
    t.integer "r4", default: 0
    t.integer "r5", default: 0
    t.integer "total", default: 0
    t.datetime "updated_at", null: false
    t.decimal "would_take_again_percent", precision: 5, scale: 2
    t.index ["faculty_id"], name: "index_rating_distributions_on_faculty_id", unique: true
  end

  create_table "registration_plans", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.integer "term_uid", null: false
    t.jsonb "courses", default: [], null: false
    t.jsonb "preferences", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["term_uid"], name: "index_registration_plans_on_term_uid"
    t.index ["user_id", "term_uid"], name: "index_registration_plans_on_user_id_and_term_uid", unique: true
  end

  create_table "related_professors", force: :cascade do |t|
    t.decimal "avg_rating", precision: 3, scale: 2
    t.datetime "created_at", null: false
    t.bigint "faculty_id", null: false
    t.string "first_name"
    t.string "last_name"
    t.bigint "related_faculty_id"
    t.string "rmp_id", null: false
    t.datetime "updated_at", null: false
    t.index ["faculty_id", "rmp_id"], name: "index_related_professors_on_faculty_id_and_rmp_id", unique: true
    t.index ["related_faculty_id"], name: "index_related_professors_on_related_faculty_id"
  end

  create_table "requirement_sets", force: :cascade do |t|
    t.bigint "degree_program_id", null: false
    t.bigint "catalog_year_id", null: false
    t.string "name", null: false
    t.string "path"
    t.string "school_name"
    t.string "department_name"
    t.text "description"
    t.integer "total_credits"
    t.string "source", default: "html", null: false
    t.boolean "needs_review", default: false, null: false
    t.string "source_digest"
    t.datetime "fetched_at"
    t.datetime "last_seen_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "reviewed_at"
    t.jsonb "hss_requirement"
    t.index ["catalog_year_id"], name: "index_requirement_sets_on_catalog_year_id"
    t.index ["degree_program_id", "catalog_year_id"], name: "idx_on_degree_program_id_catalog_year_id_10cd4884bd", unique: true
  end

  create_table "rmp_ratings", force: :cascade do |t|
    t.string "attendance_mandatory"
    t.integer "clarity_rating"
    t.text "comment"
    t.string "course_name"
    t.datetime "created_at", null: false
    t.integer "difficulty_rating"
    t.bigint "faculty_id", null: false
    t.string "grade"
    t.integer "helpful_rating"
    t.boolean "is_for_credit"
    t.boolean "is_for_online_class"
    t.datetime "rating_date"
    t.string "rating_tags"
    t.string "rmp_id", null: false
    t.integer "thumbs_down_total", default: 0
    t.integer "thumbs_up_total", default: 0
    t.datetime "updated_at", null: false
    t.boolean "would_take_again"
    t.vector "embedding", limit: 1536
    t.string "embedding_digest", limit: 64
    t.index ["embedding"], name: "index_rmp_ratings_on_embedding", opclass: :vector_cosine_ops, using: :hnsw
    t.index ["faculty_id"], name: "index_rmp_ratings_on_faculty_id"
    t.index ["rmp_id"], name: "index_rmp_ratings_on_rmp_id", unique: true
  end

  create_table "rooms", force: :cascade do |t|
    t.bigint "building_id", null: false
    t.integer "capacity"
    t.datetime "created_at", null: false
    t.integer "floor", null: false
    t.string "formal_name"
    t.string "number", null: false
    t.integer "twenty_five_live_id"
    t.datetime "updated_at", null: false
    t.index ["building_id", "number"], name: "index_rooms_on_building_id_and_number", unique: true
    t.index ["twenty_five_live_id"], name: "index_rooms_on_twenty_five_live_id", unique: true
    t.check_constraint "SUBSTRING(number FROM 1 FOR 1) !~ '^[0-9]$'::text OR SUBSTRING(number FROM 1 FOR 1) = floor::text", name: "rooms_floor_matches_number_prefix"
    t.check_constraint "capacity IS NULL OR capacity > 0", name: "rooms_capacity_positive"
    t.check_constraint "floor >= 0", name: "rooms_floor_non_negative"
  end

  create_table "section_links", force: :cascade do |t|
    t.bigint "course_id", null: false
    t.datetime "created_at", null: false
    t.integer "credit_hours"
    t.bigint "linked_course_id", null: false
    t.integer "option_group", null: false
    t.datetime "updated_at", null: false
    t.index ["course_id", "option_group", "linked_course_id"], name: "index_section_links_on_course_group_linked", unique: true
    t.index ["linked_course_id"], name: "index_section_links_on_linked_course_id"
  end

  create_table "security_events", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "event_type", null: false
    t.datetime "expires_at"
    t.string "google_subject", null: false
    t.string "jti", null: false
    t.bigint "oauth_credential_id"
    t.boolean "processed", default: false, null: false
    t.datetime "processed_at"
    t.text "processing_error"
    t.text "raw_event_data"
    t.string "reason"
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.index ["event_type"], name: "index_security_events_on_event_type"
    t.index ["expires_at"], name: "index_security_events_on_expires_at"
    t.index ["jti"], name: "index_security_events_on_jti", unique: true
    t.index ["oauth_credential_id"], name: "index_security_events_on_oauth_credential_id"
    t.index ["processed"], name: "index_security_events_on_processed"
    t.index ["user_id"], name: "index_security_events_on_user_id"
  end

  create_table "sign_in_identities", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "provider", null: false
    t.string "tenant_id", null: false
    t.string "uid", null: false
    t.string "email", null: false
    t.datetime "last_signed_in_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider", "tenant_id", "uid"], name: "index_sign_in_identities_on_provider_and_tenant_id_and_uid", unique: true
    t.index ["user_id"], name: "index_sign_in_identities_on_user_id"
  end

  create_table "solid_queue_batch_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "batch_id", null: false
    t.datetime "created_at", null: false
    t.index ["batch_id"], name: "index_solid_queue_batch_executions_on_batch_id"
    t.index ["job_id"], name: "index_solid_queue_batch_executions_on_job_id", unique: true
  end

  create_table "solid_queue_batches", force: :cascade do |t|
    t.string "active_job_batch_id"
    t.string "description"
    t.text "on_finish"
    t.text "on_success"
    t.text "on_failure"
    t.text "metadata"
    t.integer "total_jobs", default: 0, null: false
    t.integer "completed_jobs", default: 0, null: false
    t.integer "failed_jobs", default: 0, null: false
    t.datetime "enqueued_at"
    t.datetime "finished_at"
    t.datetime "failed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active_job_batch_id"], name: "index_solid_queue_batches_on_active_job_batch_id", unique: true
    t.index ["finished_at"], name: "index_solid_queue_batches_on_finished_at"
  end

  create_table "solid_queue_blocked_executions", force: :cascade do |t|
    t.string "concurrency_key", null: false
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.bigint "job_id", null: false
    t.integer "priority", default: 0, null: false
    t.string "queue_name", null: false
    t.index ["concurrency_key", "priority", "job_id"], name: "index_solid_queue_blocked_executions_for_release"
    t.index ["expires_at", "concurrency_key"], name: "index_solid_queue_blocked_executions_for_maintenance"
    t.index ["job_id"], name: "index_solid_queue_blocked_executions_on_job_id", unique: true
  end

  create_table "solid_queue_claimed_executions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.bigint "process_id"
    t.index ["job_id"], name: "index_solid_queue_claimed_executions_on_job_id", unique: true
    t.index ["process_id", "job_id"], name: "index_solid_queue_claimed_executions_on_process_id_and_job_id"
  end

  create_table "solid_queue_failed_executions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "error"
    t.bigint "job_id", null: false
    t.index ["job_id"], name: "index_solid_queue_failed_executions_on_job_id", unique: true
  end

  create_table "solid_queue_jobs", force: :cascade do |t|
    t.string "active_job_id"
    t.text "arguments"
    t.string "class_name", null: false
    t.string "concurrency_key"
    t.datetime "created_at", null: false
    t.datetime "finished_at"
    t.integer "priority", default: 0, null: false
    t.string "queue_name", null: false
    t.datetime "scheduled_at"
    t.datetime "updated_at", null: false
    t.bigint "batch_id"
    t.index ["active_job_id"], name: "index_solid_queue_jobs_on_active_job_id"
    t.index ["batch_id"], name: "index_solid_queue_jobs_on_batch_id"
    t.index ["class_name"], name: "index_solid_queue_jobs_on_class_name"
    t.index ["finished_at"], name: "index_solid_queue_jobs_on_finished_at"
    t.index ["queue_name", "finished_at"], name: "index_solid_queue_jobs_for_filtering"
    t.index ["scheduled_at", "finished_at"], name: "index_solid_queue_jobs_for_alerting"
  end

  create_table "solid_queue_pauses", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "queue_name", null: false
    t.index ["queue_name"], name: "index_solid_queue_pauses_on_queue_name", unique: true
  end

  create_table "solid_queue_processes", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "hostname"
    t.string "kind", null: false
    t.datetime "last_heartbeat_at", null: false
    t.text "metadata"
    t.string "name", null: false
    t.integer "pid", null: false
    t.bigint "supervisor_id"
    t.index ["last_heartbeat_at"], name: "index_solid_queue_processes_on_last_heartbeat_at"
    t.index ["name", "supervisor_id"], name: "index_solid_queue_processes_on_name_and_supervisor_id", unique: true
    t.index ["supervisor_id"], name: "index_solid_queue_processes_on_supervisor_id"
  end

  create_table "solid_queue_ready_executions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.integer "priority", default: 0, null: false
    t.string "queue_name", null: false
    t.index ["job_id"], name: "index_solid_queue_ready_executions_on_job_id", unique: true
    t.index ["priority", "job_id"], name: "index_solid_queue_poll_all"
    t.index ["queue_name", "priority", "job_id"], name: "index_solid_queue_poll_by_queue"
  end

  create_table "solid_queue_recurring_executions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.datetime "run_at", null: false
    t.string "task_key", null: false
    t.index ["job_id"], name: "index_solid_queue_recurring_executions_on_job_id", unique: true
    t.index ["task_key", "run_at"], name: "index_solid_queue_recurring_executions_on_task_key_and_run_at", unique: true
  end

  create_table "solid_queue_recurring_tasks", force: :cascade do |t|
    t.text "arguments"
    t.string "class_name"
    t.string "command", limit: 2048
    t.datetime "created_at", null: false
    t.text "description"
    t.string "key", null: false
    t.integer "priority", default: 0
    t.string "queue_name"
    t.string "schedule", null: false
    t.boolean "static", default: true, null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_solid_queue_recurring_tasks_on_key", unique: true
    t.index ["static"], name: "index_solid_queue_recurring_tasks_on_static"
  end

  create_table "solid_queue_scheduled_executions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.integer "priority", default: 0, null: false
    t.string "queue_name", null: false
    t.datetime "scheduled_at", null: false
    t.index ["job_id"], name: "index_solid_queue_scheduled_executions_on_job_id", unique: true
    t.index ["scheduled_at", "priority", "job_id"], name: "index_solid_queue_dispatch_all"
  end

  create_table "solid_queue_semaphores", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.string "key", null: false
    t.datetime "updated_at", null: false
    t.integer "value", default: 1, null: false
    t.index ["expires_at"], name: "index_solid_queue_semaphores_on_expires_at"
    t.index ["key", "value"], name: "index_solid_queue_semaphores_on_key_and_value"
    t.index ["key"], name: "index_solid_queue_semaphores_on_key", unique: true
  end

  create_table "student_programs", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "degree_program_id"
    t.bigint "catalog_year_id"
    t.string "role", null: false
    t.string "code"
    t.string "name", null: false
    t.string "degree"
    t.string "college"
    t.string "department"
    t.string "concentration"
    t.string "study_path"
    t.integer "catalog_term_uid"
    t.string "status", default: "active", null: false
    t.datetime "ended_at"
    t.string "source", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "plan_name"
    t.bigint "program_pathway_id"
    t.index ["catalog_year_id"], name: "index_student_programs_on_catalog_year_id"
    t.index ["degree_program_id"], name: "index_student_programs_on_degree_program_id"
    t.index ["program_pathway_id"], name: "index_student_programs_on_program_pathway_id"
    t.index ["user_id", "status"], name: "index_student_programs_on_user_id_and_status"
  end

  create_table "teacher_rating_tags", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "faculty_id", null: false
    t.integer "rmp_legacy_id", null: false
    t.integer "tag_count", default: 0
    t.string "tag_name", null: false
    t.datetime "updated_at", null: false
    t.index ["faculty_id", "rmp_legacy_id"], name: "index_teacher_rating_tags_on_faculty_id_and_rmp_legacy_id", unique: true
  end

  create_table "term_elective_courses", force: :cascade do |t|
    t.bigint "term_elective_list_id", null: false
    t.string "subject_code", null: false
    t.integer "course_number", null: false
    t.text "heading"
    t.integer "position", default: 0, null: false
    t.bigint "catalog_course_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["catalog_course_id"], name: "index_term_elective_courses_on_catalog_course_id"
    t.index ["subject_code", "course_number"], name: "index_term_elective_courses_on_subject_code_and_course_number"
    t.index ["term_elective_list_id", "subject_code", "course_number", "heading"], name: "idx_term_elective_courses_unique", unique: true, nulls_not_distinct: true
  end

  create_table "term_elective_lists", force: :cascade do |t|
    t.bigint "term_id", null: false
    t.string "url", null: false
    t.string "school"
    t.string "title"
    t.string "sha256", null: false
    t.text "body_text"
    t.datetime "fetched_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["term_id"], name: "index_term_elective_lists_on_term_id"
    t.index ["url"], name: "index_term_elective_lists_on_url", unique: true
  end

  create_table "term_processing_statuses", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "term_id", null: false
    t.string "status", null: false
    t.string "error_code"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["term_id"], name: "index_term_processing_statuses_on_term_id"
    t.index ["user_id", "term_id"], name: "index_term_processing_statuses_on_user_id_and_term_id", unique: true
  end

  create_table "terms", force: :cascade do |t|
    t.boolean "catalog_import_failed", default: false, null: false
    t.string "catalog_import_job_id"
    t.boolean "catalog_imported", default: false, null: false
    t.datetime "catalog_imported_at"
    t.boolean "catalog_importing", default: false, null: false
    t.datetime "created_at", null: false
    t.date "end_date"
    t.integer "season", null: false
    t.date "start_date"
    t.integer "uid", null: false
    t.datetime "updated_at", null: false
    t.integer "year", null: false
    t.datetime "sections_synced_at"
    t.datetime "details_synced_at"
    t.index ["uid"], name: "index_terms_on_uid", unique: true
    t.index ["year", "season"], name: "index_terms_on_year_and_season", unique: true
    t.check_constraint "season = ANY (ARRAY[1, 2, 3])", name: "terms_season_valid"
    t.check_constraint "year >= 2012", name: "terms_year_not_before_first_term"
  end

  create_table "transfer_credits", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "code", null: false
    t.string "title"
    t.integer "credits"
    t.string "source", null: false
    t.string "kind"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "code"], name: "index_transfer_credits_on_user_id_and_code", unique: true
  end

  create_table "twenty_five_live_event_categories", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "defn_state", default: 1, null: false
    t.string "name", null: false
    t.integer "sort_order"
    t.integer "twenty_five_live_id", null: false
    t.datetime "updated_at", null: false
    t.index ["twenty_five_live_id"], name: "index_twenty_five_live_event_categories_on_twenty_five_live_id", unique: true
  end

  create_table "twenty_five_live_event_custom_attributes", force: :cascade do |t|
    t.string "attribute_type"
    t.string "attribute_type_name"
    t.datetime "created_at", null: false
    t.integer "defn_state", default: 1, null: false
    t.string "multi_val"
    t.string "name", null: false
    t.integer "sort_order"
    t.integer "twenty_five_live_id", null: false
    t.datetime "updated_at", null: false
    t.index ["twenty_five_live_id"], name: "idx_on_twenty_five_live_id_bd51b01498", unique: true
  end

  create_table "twenty_five_live_organizations", force: :cascade do |t|
    t.string "code"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.string "organization_type_name"
    t.integer "twenty_five_live_id", null: false
    t.datetime "updated_at", null: false
    t.index ["twenty_five_live_id"], name: "index_twenty_five_live_organizations_on_twenty_five_live_id", unique: true
    t.check_constraint "length(TRIM(BOTH FROM name)) > 0", name: "twenty_five_live_organizations_name_not_blank"
  end

  create_table "twenty_five_live_resources", force: :cascade do |t|
    t.string "assign_perm"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.string "schedule_perm"
    t.integer "stock_level"
    t.integer "twenty_five_live_id", null: false
    t.datetime "updated_at", null: false
    t.index ["twenty_five_live_id"], name: "index_twenty_five_live_resources_on_twenty_five_live_id", unique: true
    t.check_constraint "length(TRIM(BOTH FROM name)) > 0", name: "twenty_five_live_resources_name_not_blank"
  end

  create_table "university_calendar_events", force: :cascade do |t|
    t.string "academic_term"
    t.boolean "all_day", default: false, null: false
    t.string "category"
    t.datetime "created_at", null: false
    t.text "description"
    t.datetime "end_time", null: false
    t.string "event_type_raw"
    t.string "ics_uid", null: false
    t.datetime "last_fetched_at"
    t.string "location"
    t.string "organization"
    t.text "recurrence"
    t.string "source_url"
    t.datetime "start_time", null: false
    t.text "summary", null: false
    t.bigint "term_id"
    t.datetime "updated_at", null: false
    t.index ["academic_term"], name: "index_university_calendar_events_on_academic_term"
    t.index ["category"], name: "index_university_calendar_events_on_category"
    t.index ["ics_uid"], name: "index_university_calendar_events_on_ics_uid", unique: true
    t.index ["start_time", "end_time"], name: "index_university_calendar_events_on_start_time_and_end_time"
    t.index ["term_id"], name: "index_university_calendar_events_on_term_id"
  end

  create_table "user_backfills", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.datetime "completed_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "name"], name: "index_user_backfills_on_user_id_and_name", unique: true
  end

  create_table "user_extension_configs", force: :cascade do |t|
    t.boolean "advanced_editing", default: false, null: false
    t.datetime "created_at", null: false
    t.string "default_color_lab", default: "#f6bf26", null: false
    t.string "default_color_lecture", default: "#039be5", null: false
    t.jsonb "enrolled_terms", default: [], null: false
    t.boolean "military_time", default: false, null: false
    t.boolean "show_historic_terms", default: true, null: false
    t.boolean "sync_university_events", default: false, null: false
    t.jsonb "university_event_categories"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.boolean "usage_stats_enabled"
    t.index ["user_id"], name: "index_user_extension_configs_on_user_id_unique", unique: true
  end

  create_table "user_sessions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "device_label"
    t.datetime "expires_at", null: false
    t.string "ip_address"
    t.string "jti", null: false
    t.datetime "last_seen_at"
    t.bigint "passkey_id"
    t.datetime "revoked_at"
    t.string "revoked_reason"
    t.string "source", null: false
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.bigint "user_id", null: false
    t.index ["expires_at"], name: "index_user_sessions_on_expires_at"
    t.index ["jti"], name: "index_user_sessions_on_jti", unique: true
    t.index ["passkey_id"], name: "index_user_sessions_on_passkey_id"
    t.index ["user_id", "revoked_at"], name: "index_user_sessions_on_user_id_and_revoked_at"
  end

  create_table "users", force: :cascade do |t|
    t.integer "access_level", default: 0, null: false
    t.boolean "calendar_needs_sync", default: false, null: false
    t.string "calendar_token"
    t.datetime "confirmation_sent_at"
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "created_at", null: false
    t.datetime "current_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.integer "failed_attempts", default: 0, null: false
    t.string "first_name"
    t.datetime "last_calendar_sync_at"
    t.string "last_name"
    t.datetime "last_sign_in_at"
    t.string "last_sign_in_ip"
    t.datetime "locked_at"
    t.datetime "notifications_disabled_until"
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.integer "sign_in_count", default: 0, null: false
    t.string "unconfirmed_email"
    t.string "unlock_token"
    t.datetime "updated_at", null: false
    t.boolean "friend_emails", default: true, null: false
    t.index ["access_level"], name: "index_users_on_access_level"
    t.index ["calendar_needs_sync"], name: "index_users_needing_calendar_sync", where: "calendar_needs_sync"
    t.index ["calendar_token"], name: "index_users_on_calendar_token", unique: true
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["last_calendar_sync_at"], name: "index_users_on_last_calendar_sync_at"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "webauthn_challenges", force: :cascade do |t|
    t.string "challenge", null: false
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.string "handle", null: false
    t.string "purpose", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.index ["expires_at"], name: "index_webauthn_challenges_on_expires_at"
    t.index ["handle"], name: "index_webauthn_challenges_on_handle", unique: true
    t.index ["user_id"], name: "index_webauthn_challenges_on_user_id"
  end

  add_foreign_key "academic_profiles", "users", on_delete: :cascade
  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "calendar_events", "calendars"
  add_foreign_key "calendar_events", "course_meeting_times", column: "meeting_time_id"
  add_foreign_key "calendar_events", "final_exams", on_delete: :nullify
  add_foreign_key "calendar_events", "friend_meetings"
  add_foreign_key "calendar_events", "university_calendar_events", on_delete: :nullify
  add_foreign_key "calendar_preferences", "users"
  add_foreign_key "calendars", "oauth_credentials"
  add_foreign_key "catalog_courses", "terms", column: "source_term_id"
  add_foreign_key "catalog_year_courses", "catalog_courses", on_delete: :nullify
  add_foreign_key "catalog_year_courses", "catalog_years", on_delete: :cascade
  add_foreign_key "course_meeting_time_rooms", "course_meeting_times", column: "meeting_time_id"
  add_foreign_key "course_meeting_time_rooms", "rooms"
  add_foreign_key "course_meeting_times", "courses"
  add_foreign_key "course_outcomes", "users", on_delete: :cascade
  add_foreign_key "course_prerequisites", "catalog_courses", column: "required_catalog_course_id", on_delete: :nullify
  add_foreign_key "course_prerequisites", "catalog_courses", on_delete: :cascade
  add_foreign_key "courses", "terms"
  add_foreign_key "courses_faculties", "courses"
  add_foreign_key "courses_faculties", "faculties"
  add_foreign_key "degree_programs", "degree_programs", column: "parent_program_id", on_delete: :nullify
  add_foreign_key "display_tokens", "users", on_delete: :cascade
  add_foreign_key "elective_group_courses", "catalog_courses", on_delete: :nullify
  add_foreign_key "elective_group_courses", "elective_groups", on_delete: :cascade
  add_foreign_key "elective_groups", "program_plans", on_delete: :cascade
  add_foreign_key "elective_groups", "requirement_sets", on_delete: :cascade
  add_foreign_key "enrollment_snapshots", "terms"
  add_foreign_key "enrollment_snapshots", "users"
  add_foreign_key "enrollments", "courses"
  add_foreign_key "enrollments", "terms"
  add_foreign_key "enrollments", "users"
  add_foreign_key "event_preferences", "users"
  add_foreign_key "final_exams", "courses"
  add_foreign_key "final_exams", "terms"
  add_foreign_key "finals_schedules", "terms"
  add_foreign_key "finals_schedules", "users", column: "uploaded_by_id"
  add_foreign_key "friend_group_memberships", "friend_groups", on_delete: :cascade
  add_foreign_key "friend_group_memberships", "friendships", on_delete: :cascade
  add_foreign_key "friend_group_opt_outs", "friend_groups", on_delete: :cascade
  add_foreign_key "friend_group_opt_outs", "users", on_delete: :cascade
  add_foreign_key "friend_groups", "users", on_delete: :cascade
  add_foreign_key "friend_meeting_attendees", "friend_meetings"
  add_foreign_key "friend_meeting_attendees", "users"
  add_foreign_key "friend_meeting_publications", "friend_meetings"
  add_foreign_key "friend_meetings", "terms"
  add_foreign_key "friend_meetings", "users"
  add_foreign_key "friendships", "users", column: "addressee_id"
  add_foreign_key "friendships", "users", column: "proposed_by_id"
  add_foreign_key "friendships", "users", column: "requester_id"
  add_foreign_key "mcp_feedbacks", "oauth_applications", on_delete: :nullify
  add_foreign_key "mcp_feedbacks", "users", on_delete: :cascade
  add_foreign_key "mcp_tool_calls", "oauth_applications", on_delete: :nullify
  add_foreign_key "mcp_tool_calls", "users", on_delete: :cascade
  add_foreign_key "meeting_links", "friend_meetings", on_delete: :nullify
  add_foreign_key "meeting_links", "users"
  add_foreign_key "meeting_links", "users", column: "guest_user_id", on_delete: :nullify
  add_foreign_key "oauth_access_grants", "oauth_applications", column: "application_id"
  add_foreign_key "oauth_access_grants", "users", column: "resource_owner_id"
  add_foreign_key "oauth_access_tokens", "oauth_applications", column: "application_id"
  add_foreign_key "oauth_access_tokens", "users", column: "resource_owner_id"
  add_foreign_key "oauth_credentials", "users"
  add_foreign_key "oauth_openid_requests", "oauth_access_grants", column: "access_grant_id", on_delete: :cascade
  add_foreign_key "passkey_handoffs", "passkeys", on_delete: :cascade
  add_foreign_key "passkey_handoffs", "users"
  add_foreign_key "passkeys", "users"
  add_foreign_key "program_pathway_steps", "degree_programs"
  add_foreign_key "program_pathway_steps", "program_pathways", on_delete: :cascade
  add_foreign_key "program_plan_items", "catalog_courses", on_delete: :nullify
  add_foreign_key "program_plan_items", "elective_groups", on_delete: :nullify
  add_foreign_key "program_plan_items", "program_plans", on_delete: :cascade
  add_foreign_key "program_plans", "requirement_sets", on_delete: :cascade
  add_foreign_key "rating_distributions", "faculties"
  add_foreign_key "registration_plans", "terms", column: "term_uid", primary_key: "uid", on_delete: :cascade
  add_foreign_key "registration_plans", "users", on_delete: :cascade
  add_foreign_key "related_professors", "faculties"
  add_foreign_key "related_professors", "faculties", column: "related_faculty_id"
  add_foreign_key "requirement_sets", "catalog_years"
  add_foreign_key "requirement_sets", "degree_programs"
  add_foreign_key "rmp_ratings", "faculties"
  add_foreign_key "rooms", "buildings"
  add_foreign_key "section_links", "courses", column: "linked_course_id", on_delete: :cascade
  add_foreign_key "section_links", "courses", on_delete: :cascade
  add_foreign_key "security_events", "oauth_credentials"
  add_foreign_key "security_events", "users"
  add_foreign_key "sign_in_identities", "users"
  add_foreign_key "solid_queue_batch_executions", "solid_queue_batches", column: "batch_id", on_delete: :cascade
  add_foreign_key "solid_queue_batch_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_blocked_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_claimed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_failed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_ready_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_recurring_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_scheduled_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "student_programs", "catalog_years", on_delete: :nullify
  add_foreign_key "student_programs", "degree_programs", on_delete: :nullify
  add_foreign_key "student_programs", "program_pathways", on_delete: :nullify
  add_foreign_key "student_programs", "users", on_delete: :cascade
  add_foreign_key "teacher_rating_tags", "faculties"
  add_foreign_key "term_elective_courses", "catalog_courses", on_delete: :nullify
  add_foreign_key "term_elective_courses", "term_elective_lists", on_delete: :cascade
  add_foreign_key "term_elective_lists", "terms", on_delete: :cascade
  add_foreign_key "term_processing_statuses", "terms"
  add_foreign_key "term_processing_statuses", "users"
  add_foreign_key "transfer_credits", "users", on_delete: :cascade
  add_foreign_key "university_calendar_events", "terms"
  add_foreign_key "user_backfills", "users", on_delete: :cascade
  add_foreign_key "user_extension_configs", "users"
  add_foreign_key "user_sessions", "passkeys"
  add_foreign_key "user_sessions", "users"
  add_foreign_key "webauthn_challenges", "users"
end
