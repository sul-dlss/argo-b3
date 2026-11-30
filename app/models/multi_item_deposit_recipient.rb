# frozen_string_literal: true

# An additional recipient of a Multi-Item Deposit's settled Notifications, chosen by its owner at Deposit Initiation.
# Being a recipient lets the user view the Multi-Item Deposit, but grants no other permissions.
class MultiItemDepositRecipient < ApplicationRecord
  belongs_to :multi_item_deposit_action
  belongs_to :user
end
