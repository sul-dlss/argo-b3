# frozen_string_literal: true

# Policy for Multi-Item Deposits. Only the owner can run steps, edit, or delete one; once it is submitted, its
# additional recipients can also view it (a Multi-Item Deposit that isn't submitted is shown by its edit page).
class MultiItemDepositActionPolicy < ApplicationPolicy
  alias_rule :update?, :edit?, :destroy?, to: :manage?

  # Pre-checks do not apply to scopes, so admins are checked here.
  relation_scope do |relation|
    admin? ? relation : relation.where(user:)
  end

  def manage?
    record.user_id == user.id
  end

  def show?
    manage? || (record.submitted_step? && record.recipient?(user))
  end
end
