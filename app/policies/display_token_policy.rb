# frozen_string_literal: true

# Display tokens belong to the person who made them. The display itself never
# reaches this policy: GET /display/today finds a token by its value alone.
class DisplayTokenPolicy < ApplicationPolicy
  def index?   = user.present?
  def create?  = user.present?
  def destroy? = owner_of_record?

  class Scope < ApplicationPolicy::Scope
    def resolve = user ? scope.where(user: user) : scope.none
  end
end
