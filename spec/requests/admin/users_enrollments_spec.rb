# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Admin user enrollments", type: :request do
  let(:admin) { create(:user, :super_admin) }
  let(:user)  { create(:user) }

  before do
    sign_in admin
  end

  describe "GET /admin/users/:id" do
    it "shows the instructor name when the directory gave no display name" do
      faculty = create(:faculty, first_name: "Zelda", last_name: "Quill", display_name: nil)
      course = create(:course)
      course.faculties << faculty
      create(:enrollment, user: user, course: course)

      get admin_user_path(user)

      expect(response.body).to include("Zelda Quill")
    end

    it "links each enrolled course to its admin page" do
      course = create(:course)
      create(:enrollment, user: user, course: course)

      get admin_user_path(user)

      expect(response.body).to include(%(href="#{admin_course_path(course)}"))
    end
  end
end
