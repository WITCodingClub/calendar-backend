# frozen_string_literal: true

class UserPolicy < ApplicationPolicy
  def index?   = admin?
  def show?    = record == user || admin?
  def create?  = admin?
  def update?  = record == user || super_admin?
  def destroy? = can_perform_destructive_action?

  def revoke_oauth_credential?   = super_admin?
  def refresh_oauth_credential?  = super_admin?
  def force_calendar_sync?       = super_admin?
  def manage_friendships?        = super_admin?

  def view_oauth_credentials?    = super_admin?
  # Sessions are what an admin acts on when a student reports a compromise, so
  # any admin can see and end them. The OAuth credentials expose tokens, so
  # they need a super admin.
  def view_sessions?             = admin?
  def revoke_session?            = admin?
  def view_enrollments?          = super_admin?
  def view_access_level?         = super_admin?
  # An owner has powers that a super admin does not (AdminAccess), so only an
  # owner can change the level of an owner.
  def edit_access_level?         = super_admin? && (owner? || !record.owner?)

  # The levels that the user can give to the record. Only an owner makes an owner.
  def assignable_access_levels
    return [] unless edit_access_level?

    owner? ? User.access_levels.keys : User.access_levels.keys - [ "owner" ]
  end

  class Scope < ApplicationPolicy::Scope
    def resolve = user&.admin_access? ? scope.all : scope.where(id: user&.id)
  end
end
