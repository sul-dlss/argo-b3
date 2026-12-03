# frozen_string_literal: true

# Model for an Argo user.
class User < ApplicationRecord
  has_many :bulk_actions, dependent: :destroy
  has_many :multi_item_deposit_actions, dependent: :destroy
  has_many :pinned_objects, dependent: :destroy
  has_many :pinned_searches, dependent: :destroy
  has_many :pinned_tags, dependent: :destroy
  has_one :last_search, dependent: :delete
  has_many :tracked_deposits, dependent: :destroy
  has_many :tracked_deposit_recipients, dependent: :delete_all
  has_many :multi_item_deposit_recipients, dependent: :delete_all
  has_many :email_opt_outs, dependent: :delete_all
  has_many :notifications, as: :recipient, dependent: :destroy, class_name: 'Noticed::Notification'

  EMAIL_SUFFIX = '@stanford.edu'

  # @param query [String] the start of a name (or of any word in it) or SUNet ID
  # @return [ActiveRecord::Relation<User>] the users whose name or SUNet ID matches, by name
  def self.search(query)
    prefix = "#{sanitize_sql_like(query)}%"
    where('name ILIKE :prefix OR name ILIKE :word_prefix OR email_address ILIKE :prefix',
          prefix:, word_prefix: "% #{prefix}").order(:name)
  end

  def sunetid
    email_address.delete_suffix(EMAIL_SUFFIX)
  end

  # @return [String] the user's name and SUNet ID, as users are chosen (e.g., as additional recipients)
  def label
    "#{name} (#{sunetid})"
  end

  # @param notifier_kind [String] one of EmailOptOut::NOTIFIER_KINDS
  # @return [Boolean] whether the user gets that kind of Notification email (they haven't opted out of it)
  def email_on?(notifier_kind)
    !email_opt_outs.exists?(notifier_kind:)
  end
end
