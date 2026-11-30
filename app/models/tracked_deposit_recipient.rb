# frozen_string_literal: true

# An additional recipient of a Single-Object Deposit's Notifications, chosen by the depositing user.
# Being a recipient grants no permissions.
class TrackedDepositRecipient < ApplicationRecord
  belongs_to :tracked_deposit
  belongs_to :user
end
