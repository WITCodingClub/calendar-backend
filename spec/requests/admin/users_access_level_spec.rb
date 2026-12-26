# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Admin user access level", type: :request do
  let(:super_admin) { create(:user, :super_admin) }
  let(:owner)       { create(:user, access_level: :owner) }
  let(:student)     { create(:user) }

  before do
    stub_request(:get, "https://api.github.com/repos/WITCodingClub/calendar/releases/latest")
      .to_return(status: 200, body: { tag_name: "v0.0.0" }.to_json)
  end

  def set_level(user, level)
    patch admin_user_path(user), params: { user: { access_level: level } }
  end

  def offered_levels(user)
    get edit_admin_user_path(user)
    response.parsed_body.css("select[name='user[access_level]'] option").pluck("value")
  end

  context "as a super admin" do
    before { sign_in super_admin }

    it "changes a level below owner" do
      set_level(student, "admin")

      expect(student.reload).to be_admin
    end

    it "cannot make an owner, of itself or of anyone else" do
      [ super_admin, student ].each do |user|
        expect { set_level(user, "owner") }.not_to(change { user.reload.access_level })
        expect(flash[:alert]).to eq("You are not authorized to perform this action.")
      end
    end

    it "cannot change the level of an owner" do
      set_level(owner, "user")

      expect(owner.reload).to be_owner
    end

    it "is not offered the owner level, or any level for an owner" do
      expect(offered_levels(student)).to eq(%w[user admin super_admin])
      expect(offered_levels(owner)).to be_empty
    end
  end

  context "as an owner" do
    before { sign_in owner }

    it "makes and removes an owner" do
      expect(offered_levels(student)).to eq(%w[user admin super_admin owner])

      set_level(student, "owner")
      expect(student.reload).to be_owner

      set_level(student, "user")
      expect(student.reload).to be_user
    end
  end
end
