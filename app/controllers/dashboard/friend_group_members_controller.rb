# frozen_string_literal: true

module Dashboard
  # Removes friends from a friend group, from the friends page.
  # The member id in the path is the friend's user public id.
  class FriendGroupMembersController < Dashboard::ApplicationController
    include FriendGroupsFlag
    include Dashboard::FriendGroupLookup

    before_action :set_group

    def destroy
      authorize @group, :manage_members?

      friendship = friendship_with(params[:id])
      membership = friendship && @group.memberships.find_by(friendship: friendship)
      return redirect_to dashboard_friends_path, alert: "Friend not found in this group." unless membership

      membership.destroy!
      redirect_to dashboard_friends_path, notice: "Removed from \"#{@group.name}\"."
    end

    private

    def set_group
      @group = find_group(params[:friend_group_id])
    end

    def friendship_with(friend_public_id)
      Friendship.accepted_between(current_user, User.find_by_public_id(friend_public_id))
    end
  end
end
