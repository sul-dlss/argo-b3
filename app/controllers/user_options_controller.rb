# frozen_string_literal: true

# Controller for Argo user select options, e.g., for choosing the additional recipients of a Deposit's Notifications
# with a Tom Select field that loads options as the user types. Users are matched by name or SUNet ID; a blank query
# returns none. The current user is left out, since they are notified anyway.
class UserOptionsController < ApplicationController
  LIMIT = 25

  # Any Argo user may choose any other as a recipient; being a recipient grants no permissions.
  skip_verify_authorized

  def index
    render json: users.map { |user| { value: user.id, text: user.label } }
  end

  private

  def users
    query = params[:q].to_s.strip
    return [] if query.blank?

    User.search(query).where.not(id: current_user.id).limit(LIMIT)
  end
end
