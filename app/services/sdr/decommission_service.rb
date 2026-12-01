# frozen_string_literal: true

module Sdr
  # Decommissions an Item, recording the SDRO JIRA ticket that requested it: tags the item with the ticket, then, in a
  # new version, withdraws its releases, removes it from its collections and removes its files, makes it dark under
  # the Graveyard APO with that APO's defaults, and deposits it. Files stay in Preservation.
  class DecommissionService
    # A subclass of Sdr::Repository::Error, so callers can handle any SDR update failure together.
    class Error < Sdr::Repository::Error; end
    # Raised when the object can't be decommissioned (e.g., it is not an Item, or it has a Draft); its message, which
    # gives the reason, is for the user.
    class CannotDecommissionError < Error; end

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

    # @raise [CannotDecommissionError] if the object can't be decommissioned
    # @raise [Error] if updating SDR fails
    # @return [Integer, nil] the version that decommissioned and deposited the item; nil if it was already
    #   decommissioned, since it is governed by the Graveyard APO
    def call
      check_item!
      return if cocina_object.administrative.hasAdminPolicy == Settings.graveyard_apo_druid

      check_content!
      check_version!
      decommission!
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
      opened_cocina_object.version
    end

    def open_version!
      version_service.open(description: version_description, opening_user_name: user_name)
    end

    def check_item!
      raise CannotDecommissionError, I18n.t('decommission.errors.not_item') unless CocinaSupport.item?(cocina_object)
    end

    def check_content!
      raise CannotDecommissionError, I18n.t('decommission.errors.content_busy') if Content.where(druid:).any?(&:busy?)
    end

    def check_version!
      # Openable means closed, with no active workflow.
      return if version_service.openable?
      raise CannotDecommissionError, I18n.t('decommission.errors.active_workflow') unless version_service.open?
      # An open first version has never been deposited.
      raise CannotDecommissionError, I18n.t('decommission.errors.never_deposited') if version_service.version == 1

      raise CannotDecommissionError, I18n.t('decommission.errors.draft')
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

    # Replaces the item's access with the Graveyard APO's default access, which must be dark.
    def apply_graveyard_defaults!
      Dor::Services::Client.object(druid).apply_admin_policy_defaults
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
