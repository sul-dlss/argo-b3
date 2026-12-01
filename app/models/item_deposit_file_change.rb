# frozen_string_literal: true

# A file that checking files (structuring) found an Item Deposit will add, delete, or update in its existing Item.
# Files are matched by filepath, so a file in both the Item's current structure and the new one is updated, whether
# or not its contents changed.
class ItemDepositFileChange < ApplicationRecord
  belongs_to :item_deposit_action

  # The database also checks these values, since they are recorded with insert_all!.
  enum :change_type, { added: 'added', deleted: 'deleted', updated: 'updated' }, validate: true
end
