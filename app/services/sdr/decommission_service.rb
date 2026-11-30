# frozen_string_literal: true

module Sdr
  # Decommissions an Item, recording the SDRO JIRA ticket that requested it: tags the item with the ticket, then, in a
  # new version, withdraws its releases, removes it from its collections and removes its files, makes it dark under
  # the Graveyard APO with that APO's defaults, and deposits it. Files stay in Preservation.
  class DecommissionService
    # A subclass of Sdr::Repository::Error, so callers can handle any SDR update failure together.
    class Error < Sdr::Repository::Error; end
    # Superclass of the reasons the object can't be decommissioned; its message is for the user.
    class CannotDecommissionError < Error; end
    # Raised when the object is not an Item (e.g., a Virtual Object or a collection).
    class NotItemError < CannotDecommissionError; end
    # Raised when the item has never been deposited, so it should be purged instead.
    class NeverDepositedError < CannotDecommissionError; end
    # Raised when the item has a Draft.
    class DraftError < CannotDecommissionError; end
    # Raised when a workflow is active for the item (e.g., it is accessioning) or has a process in error.
    class ActiveWorkflowError < CannotDecommissionError; end
    # Raised when a Content for the item is staging or discovering.
    class ContentBusyError < CannotDecommissionError; end

    def self.call(...)
      new(...).call
    end

    # @param druid [String] the druid of the item
    # @param jira_ticket [String] the SDRO ticket that requested the decommission (e.g., "SDRO-123")
    # @param user_name [String] the sunetid of the user decommissioning the item
    # @param lane_id [String] the lane for releasing and accessioning
    def initialize(druid:, jira_ticket:, user_name:, lane_id: 'default')
      @druid = druid
      @jira_ticket = jira_ticket
      @user_name = user_name
      @lane_id = lane_id
    end

    # @raise [CannotDecommissionError] if the object can't be decommissioned (see the subclasses)
    # @raise [Error] if updating SDR fails
    # @return [Boolean] true if decommissioned; false if it was already, since it is governed by the Graveyard APO
    def call
      check_item!
      return false if cocina_object.administrative.hasAdminPolicy == Settings.graveyard_apo_druid

      check_content!
      check_version!
      decommission!
      true
    rescue Dor::Services::Client::Error, Sdr::AdministrativeTags::Error => e
      raise Error, "Decommissioning failed: #{e.message}"
    end

    # @return [String] the description of the version that decommissions the item
    def version_description
      "Decommissioned per #{jira_ticket}"
    end

    private

    attr_reader :druid, :jira_ticket, :user_name, :lane_id

    def decommission!
      # Read before removing the item from its collections, since it may be released by following their tags.
      targets = released_targets
      Sdr::AdministrativeTags.create(druid:, tags: ["Ticket : #{jira_ticket}"])
      opened_cocina_object = open_version!
      withdraw_releases!(targets)
      update!(decommissioned(opened_cocina_object))
      apply_graveyard_defaults!
      Content.delete_mutable_and_staged_files(druid:)
      # Without files, the item is not assembled (e.g., a web archive seed would generate a thumbnail).
      version_service.close(user_name:, lane_id:)
    end

    def open_version!
      version_service.open(description: version_description, opening_user_name: user_name)
    end

    def check_item!
      raise NotItemError, I18n.t('decommission.errors.not_item') unless CocinaSupport.item?(cocina_object)
    end

    def check_content!
      raise ContentBusyError, I18n.t('decommission.errors.content_busy') if Content.where(druid:).any?(&:busy?)
    end

    def check_version!
      return if version_service.closed? && version_service.openable?
      raise ActiveWorkflowError, I18n.t('decommission.errors.active_workflow') unless version_service.open?
      # An open first version has never been deposited.
      raise NeverDepositedError, I18n.t('decommission.errors.never_deposited') if version_service.version == 1

      raise DraftError, I18n.t('decommission.errors.draft')
    end

    # @return [Array<String>] the targets the item is released to, by its own tags or its collections'
    def released_targets
      Sdr::Repository.release_tags(druid:, public: true).select(&:release).map(&:to).uniq
    end

    def withdraw_releases!(targets)
      targets.each do |target|
        Sdr::Repository.create_release_tag(druid:, user_name:, release_target: target, release: false, lane_id:)
      end
    end

    # Dark, with no embargo, collections, or files, governed by the Graveyard APO.
    def decommissioned(opened_cocina_object)
      opened_cocina_object.new(
        access: { view: 'dark', download: 'none' },
        administrative: opened_cocina_object.administrative.new(hasAdminPolicy: Settings.graveyard_apo_druid),
        structural: opened_cocina_object.structural.new(contains: [], isMemberOf: [])
      )
    end

    # The defaults replace the item's access, so the item is made dark again if the Graveyard APO's isn't.
    def apply_graveyard_defaults!
      Dor::Services::Client.object(druid).apply_admin_policy_defaults
      defaulted_cocina_object = Sdr::Repository.find(druid:)
      return if CocinaSupport.dark?(defaulted_cocina_object)

      access = defaulted_cocina_object.access.to_h.except(:embargo, :location)
                                      .merge(view: 'dark', download: 'none', controlledDigitalLending: false)
      update!(defaulted_cocina_object.new(access:))
    end

    def update!(updated_cocina_object)
      Sdr::Repository.update(cocina_object: updated_cocina_object, user_name:, description: version_description)
    end

    def cocina_object
      @cocina_object ||= Sdr::Repository.find(druid:)
    end

    def version_service
      @version_service ||= Sdr::VersionService.new(druid:)
    end
  end
end
