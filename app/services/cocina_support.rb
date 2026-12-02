# frozen_string_literal: true

# Methods for working with cocina objects
class CocinaSupport
  extend Dry::Monads[:result]

  # Validates a cocina model instance
  # @param [Cocina::Models::DRO,Cocina::Models::Collection,Cocina::Models::AdminPolicy] cocina_object
  # @param [Hash] params the changed model parameters
  # @return [Dry::Monads::Success] if validation passes
  # @return [Dry::Monads::Failure] if validation fails
  def self.validate(cocina_object, **params)
    Cocina::Models.build(cocina_object.to_h.merge(**params))
    Success()
  rescue Cocina::Models::Error => e
    Failure(e.message)
  end

  # @param cocina_hash [Hash] a hash representing a Cocina model with metadata
  # @return [Cocina::Models::DROWithMetadata, Cocina::Models::CollectionWithMetadata, Cocina::Models::AdminPolicyWithMetadata]
  def self.build_from_cocina_hash(cocina_hash)
    created = cocina_hash.delete(:created)
    modified = cocina_hash.delete(:modified)
    lock = cocina_hash.delete(:lock)
    cocina_object = Cocina::Models.build(cocina_hash, validate: false)
    Cocina::Models.with_metadata(cocina_object, lock, created:, modified:)
  end

  # @param cocina_object [Cocina::Models::DRO, Cocina::Models::Collection, Cocina::Models::AdminPolicy]
  # @return [Boolean] true if the object is an Agreement
  def self.agreement?(cocina_object)
    cocina_object.type == Cocina::Models::ObjectType.agreement
  end

  # @param cocina_object [Cocina::Models::DRO, Cocina::Models::Collection, Cocina::Models::AdminPolicy]
  # @return [Boolean] true if the object is a geo object
  def self.geo?(cocina_object)
    cocina_object.type == Cocina::Models::ObjectType.geo
  end

  # @param cocina_object [Cocina::Models::DRO, Cocina::Models::Collection, Cocina::Models::AdminPolicy]
  # @return [Boolean] true if the object is a web archive seed
  def self.webarchive_seed?(cocina_object)
    cocina_object.type == Cocina::Models::ObjectType.webarchive_seed
  end

  # A Virtual Object is identified by structure (its member orders reference other objects), not by type.
  # @param cocina_object [Cocina::Models::DRO, Cocina::Models::Collection, Cocina::Models::AdminPolicy]
  # @return [Boolean] true if the object is a Virtual Object
  def self.virtual_object?(cocina_object)
    return false unless cocina_object.dro?

    Array(cocina_object.structural&.hasMemberOrders).any? { |member_order| member_order.members.present? }
  end

  # @param cocina_object [Cocina::Models::DRO, Cocina::Models::RequestDRO]
  # @return [Array<String>] the constituent druids, in order (empty unless a Virtual Object)
  def self.constituent_druids(cocina_object)
    return [] unless cocina_object.structural

    Array(cocina_object.structural.hasMemberOrders.first&.members)
  end

  # @param cocina_object [Cocina::Models::DRO, Cocina::Models::Collection, Cocina::Models::AdminPolicy]
  # @return [Boolean] true if the object is an Item, i.e., a DRO that is not an Agreement or a Virtual Object
  def self.item?(cocina_object)
    cocina_object.dro? && !agreement?(cocina_object) && !virtual_object?(cocina_object)
  end

  # @param cocina_object [Cocina::Models::DRO, Cocina::Models::Collection, Cocina::Models::AdminPolicy]
  # @return [Boolean] true if the object is an Item or a Virtual Object, i.e., a DRO that is not an Agreement
  def self.item_or_virtual_object?(cocina_object)
    cocina_object.dro? && !agreement?(cocina_object)
  end

  # Items, Virtual Objects, and Agreements have Content (see GLOSSARY), so their files are managed.
  # @param cocina_object [Cocina::Models::DRO, Cocina::Models::Collection, Cocina::Models::AdminPolicy]
  # @return [Boolean] true if the object is a DRO
  def self.object_type_with_content?(cocina_object)
    cocina_object.dro?
  end

  # @param cocina_object [Cocina::Models::DRO, Cocina::Models::Collection, Cocina::Models::AdminPolicy]
  # @return [Boolean] true if the object is dark (APOs have no access, so are never dark)
  def self.dark?(cocina_object)
    return false if cocina_object.admin_policy?

    cocina_object.access.view == 'dark'
  end

  # @param cocina_object [Cocina::Models::DRO, Cocina::Models::Collection, Cocina::Models::AdminPolicy]
  # @return [Boolean] true if the object is citation-only (APOs have no access, so are never citation-only)
  def self.citation_only?(cocina_object)
    return false if cocina_object.admin_policy?

    cocina_object.access.view == 'citation-only'
  end

  # Matches the display title DSA indexes (Search::Fields::TITLE): Cocina Display's primary title, or else the first
  # title (e.g., when the only title is uniform).
  # @param cocina_object [Cocina::Models::DRO, Cocina::Models::Collection, Cocina::Models::AdminPolicy]
  # @return [String, nil] the display title, or nil if the object has no title
  def self.title(cocina_object)
    record = cocina_display_record(cocina_object)
    (record.primary_title || record.all_titles.first)&.display_title.presence
  end

  # Skips structural, since converting its files to a hash can be most of the work for an object with many files.
  # @param cocina_object [Cocina::Models::DRO, Cocina::Models::Collection, Cocina::Models::AdminPolicy]
  # @return [CocinaDisplay::CocinaRecord]
  def self.cocina_display_record(cocina_object)
    cocina_hash = cocina_object.attributes.except(:structural)
                               .transform_values { |value| value.is_a?(Dry::Struct) ? value.to_h : value }
    CocinaDisplay::CocinaRecord.new(cocina_hash.with_indifferent_access)
  end
  private_class_method :cocina_display_record

  # The FOLIO Instance HRID that DSA refreshes the description from (the FOLIO link marked Refresh on deposit).
  # @param cocina_object [Cocina::Models::DRO, Cocina::Models::Collection, Cocina::Models::AdminPolicy]
  # @return [String, nil] nil if the object has no FOLIO link to refresh from
  def self.folio_refresh_catalog_record_id(cocina_object)
    return if cocina_object.admin_policy?

    Array(cocina_object.identification&.catalogLinks)
      .find { |link| link.catalog == 'folio' && link.refresh }&.catalogRecordId
  end
end
