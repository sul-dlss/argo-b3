# frozen_string_literal: true

module CocinaObjectMutators
  # Mapper for merging a CocinaModels::Dro with an existing Cocina::Models::DROWithMetadata.
  class DroMutator < BaseMutator
    # @param file_access_overwrite [Contents::FileAccessOverwrite, nil] the form's decision to apply the access to files
    def initialize(file_access_overwrite: nil, **)
      @file_access_overwrite = file_access_overwrite
      super(**)
    end

    private

    attr_reader :file_access_overwrite

    def build_new_cocina_props # rubocop:disable Metrics/AbcSize
      super.tap do |new_cocina_props|
        new_cocina_props[:access][:view] = cocina_model.access_view
        new_cocina_props[:access][:download] = cocina_model.access_download
        new_cocina_props[:access][:location] = cocina_model.access_location
        new_cocina_props[:identification][:barcode] = cocina_model.barcode.presence
        new_cocina_props[:type] = cocina_model.content_type
        new_cocina_props[:structural] ||= {}
        new_cocina_props[:structural][:hasMemberOrders] = build_member_orders
        new_cocina_props[:structural][:isMemberOf] = cocina_model.collection_druids

        update_embargo(new_cocina_props[:access])
        update_file_shelve(new_cocina_props)
        update_file_access(new_cocina_props)
      end
    end

    # Changing the content type away from webarchive-binary makes each file's Shelve follow its Publish.
    def update_file_shelve(new_cocina_props)
      return if request_object?

      separate_shelve = Contents::SeparateShelve.new(previous_content_type: cocina_object.type,
                                                     content_type: new_cocina_props[:type])
      return unless separate_shelve.apply?

      separate_shelve.apply_to_cocina_structural!(new_cocina_props[:structural])
    end

    # Updated with the access, since cocina rejects a dark object with files that are not dark.
    def update_file_access(new_cocina_props)
      return if request_object?

      # Without a form's decision (e.g., bulk rights), only dark is applied.
      overwrite = file_access_overwrite ||
                  Contents::FileAccessOverwrite.new(previous_access: cocina_object.access,
                                                    access: new_cocina_props[:access], overwrite: false)
      return unless overwrite.apply?

      overwrite.apply_to_cocina_structural!(new_cocina_props[:structural])
    end

    def update_embargo(access_hash)
      if cocina_model.embargo_release_date.blank?
        access_hash.delete(:embargo)
      else
        access_hash[:embargo] = {
          # Cocina::Models::Embargo requires a DateTime, not the Time that the attribute casts to.
          releaseDate: cocina_model.embargo_release_date.to_datetime,
          view: cocina_model.embargo_view,
          download: cocina_model.embargo_download,
          location: cocina_model.embargo_location
        }.compact
      end
    end

    # Keeps a Virtual Object's constituents, which the model does not hold.
    def build_member_orders
      member_order = {
        members: CocinaSupport.constituent_druids(cocina_object).presence,
        viewingDirection: cocina_model.viewing_direction.presence
      }.compact
      member_order.empty? ? [] : [member_order]
    end
  end
end
