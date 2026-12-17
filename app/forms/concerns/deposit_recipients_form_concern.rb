# frozen_string_literal: true

# Concern for a form that deposits, letting the depositing user choose other Argo users to be notified about the
# Deposit: a Single-Object Deposit (see TrackedDeposit) or a Multi-Item Deposit (see MultiItemDeposit::DepositForm).
# A Single-Object Deposit's recipients (tracked by SingleObjectDepositConcern) are chosen afresh for each Deposit, so
# the field starts empty. Forms that edit a cocina object declare recipient_ids form-only.
module DepositRecipientsFormConcern
  extend ActiveSupport::Concern

  included do
    # The ids of the additional recipients.
    attribute :recipient_ids, array: true, default: -> { [] }
    # Removes the blank value submitted by the multiple select.
    normalizes_array_compact_blank :recipient_ids
  end

  # @return [ActiveRecord::Relation<User>] the additional recipients
  def recipients
    User.where(id: recipient_ids)
  end

  # @return [Array<Array(String, Integer)>] [label, id] pairs for the chosen recipients, for the select
  def recipient_options
    recipients.order(:name).map { |user| [user.label, user.id] }
  end
end
