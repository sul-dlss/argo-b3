# frozen_string_literal: true

require 'rails_helper'

RSpec.describe CocinaSupport do
  describe '#validate' do
    subject(:result) { described_class.validate(cocina_object, **params) }

    context 'when the cocina object is valid' do
      let(:cocina_object) do
        build(:dro)
      end

      let(:params) { { type: Cocina::Models::ObjectType.book } }

      it 'returns a Success monad' do
        expect(result).to be_success
      end
    end

    context 'when the cocina object is invalid' do
      let(:cocina_object) do
        build(:dro)
      end

      let(:params) { { type: 'InvalidType' } }

      it 'returns a Failure monad with the validation error message' do
        expect(result).to be_failure
        expect(result.failure).to include("Unknown type: 'InvalidType'")
      end
    end
  end

  describe '#build_from_cocina_hash' do
    subject(:cocina_object) { described_class.build_from_cocina_hash(cocina_hash) }

    let(:cocina_with_metadata) { build(:dro_with_metadata) }
    let(:cocina_hash) { cocina_with_metadata.to_h }

    it 'builds a cocina model with metadata' do
      expect(cocina_object).to be_a(Cocina::Models::DROWithMetadata)
      expect(cocina_object.externalIdentifier).to eq(cocina_with_metadata.externalIdentifier)
      expect(cocina_object.lock).to eq(cocina_with_metadata.lock)
      expect(cocina_object.created).to eq(cocina_with_metadata.created)
      expect(cocina_object.modified).to eq(cocina_with_metadata.modified)
    end

    it 'removes the metadata keys from the given hash' do
      expect { cocina_object }.to change { cocina_hash.key?(:lock) }.from(true).to(false)
      expect(cocina_hash).not_to have_key(:created)
      expect(cocina_hash).not_to have_key(:modified)
    end
  end

  describe '.agreement?, .virtual_object?, .item?, .item_or_virtual_object?, and .object_type_with_content?' do
    let(:item) { build(:dro, type: Cocina::Models::ObjectType.book) }
    let(:agreement) { build(:dro, type: Cocina::Models::ObjectType.agreement) }
    let(:virtual_object) do
      build(:dro, type: Cocina::Models::ObjectType.image)
        .new(structural: { hasMemberOrders: [{ members: ['druid:bc123df4567'] }] })
    end
    let(:empty_member_orders) do
      build(:dro, type: Cocina::Models::ObjectType.book)
        .new(structural: { hasMemberOrders: [{ viewingDirection: 'left-to-right' }] })
    end
    let(:collection) { build(:collection) }
    let(:admin_policy) { build(:admin_policy) }

    it 'identifies an Item' do
      expect(described_class.item?(item)).to be true
      expect(described_class.item?(empty_member_orders)).to be true
      expect(described_class.agreement?(item)).to be false
      expect(described_class.virtual_object?(item)).to be false
    end

    it 'identifies an Agreement' do
      expect(described_class.agreement?(agreement)).to be true
      expect(described_class.item?(agreement)).to be false
    end

    it 'identifies a Virtual Object' do
      expect(described_class.virtual_object?(virtual_object)).to be true
      expect(described_class.item?(virtual_object)).to be false
    end

    it 'does not identify a Collection or APO as an Item' do
      expect(described_class.item?(collection)).to be false
      expect(described_class.item?(admin_policy)).to be false
      expect(described_class.virtual_object?(collection)).to be false
    end

    it 'identifies Items and Virtual Objects' do
      expect(described_class.item_or_virtual_object?(item)).to be true
      expect(described_class.item_or_virtual_object?(virtual_object)).to be true
      expect(described_class.item_or_virtual_object?(agreement)).to be false
      expect(described_class.item_or_virtual_object?(collection)).to be false
      expect(described_class.item_or_virtual_object?(admin_policy)).to be false
    end

    it 'identifies Items, Virtual Objects, and Agreements as object types with Content' do
      expect(described_class.object_type_with_content?(item)).to be true
      expect(described_class.object_type_with_content?(agreement)).to be true
      expect(described_class.object_type_with_content?(virtual_object)).to be true
      expect(described_class.object_type_with_content?(collection)).to be false
      expect(described_class.object_type_with_content?(admin_policy)).to be false
    end
  end

  describe '.geo?' do
    it 'identifies a geo object' do
      expect(described_class.geo?(build(:dro, type: Cocina::Models::ObjectType.geo))).to be true
      expect(described_class.geo?(build(:dro, type: Cocina::Models::ObjectType.image))).to be false
      expect(described_class.geo?(build(:collection))).to be false
    end
  end

  describe '.webarchive_seed?' do
    it 'identifies a web archive seed' do
      expect(described_class.webarchive_seed?(build(:dro, type: Cocina::Models::ObjectType.webarchive_seed))).to be true
      expect(described_class.webarchive_seed?(build(:dro, type: Cocina::Models::ObjectType.image))).to be false
      expect(described_class.webarchive_seed?(build(:collection))).to be false
    end
  end

  describe '.dark?' do
    it 'is true for a dark object' do
      expect(described_class.dark?(build(:dro).new(access: { view: 'dark', download: 'none' }))).to be true
    end

    it 'is false for an object that is not dark' do
      expect(described_class.dark?(build(:dro).new(access: { view: 'world', download: 'world' }))).to be false
    end

    it 'is false for an APO' do
      expect(described_class.dark?(build(:admin_policy))).to be false
    end
  end

  describe '.citation_only?' do
    it 'is true for a citation-only object' do
      expect(described_class.citation_only?(build(:dro).new(access: { view: 'citation-only', download: 'none' })))
        .to be true
    end

    it 'is false for an object that is not citation-only' do
      expect(described_class.citation_only?(build(:dro).new(access: { view: 'world', download: 'world' }))).to be false
    end

    it 'is false for an APO' do
      expect(described_class.citation_only?(build(:admin_policy))).to be false
    end
  end

  describe '.title' do
    let(:dro) { build(:dro, title: 'My title') }

    it 'returns the title of an object without catalog links' do
      expect(described_class.title(dro)).to eq 'My title'
    end

    it 'includes the part label from the Folio catalog link' do
      cocina_object = dro.new(identification: dro.identification.new(
        catalogLinks: [{ catalog: 'folio', catalogRecordId: 'a123', refresh: true, partLabel: 'Vol. 1' }]
      ))

      expect(described_class.title(cocina_object)).to eq 'My title, Vol. 1'
    end

    it 'returns the title of an APO' do
      expect(described_class.title(build(:admin_policy, title: 'My APO'))).to eq 'My APO'
    end

    context 'when the title is grouped' do
      let(:cocina_object) do
        object = build(:dro, id: 'druid:bc123df4567')
        object.new(description: object.description.new(title: [{ groupedValue: [{ value: 'Maps' }] }]))
      end

      it 'returns nil' do
        expect(described_class.title(cocina_object)).to be_nil
      end
    end

    context 'when the title is grouped and has a FOLIO part label' do
      let(:cocina_object) do
        object = build(:dro, id: 'druid:bc123df4567')
        catalog_link = { catalog: 'folio', catalogRecordId: 'in1234', refresh: true, partLabel: 'Vol. 1', sortKey: '1' }
        object.new(description: object.description.new(title: [{ groupedValue: [{ value: 'Maps' }] }]),
                   identification: object.identification.new(catalogLinks: [catalog_link]))
      end

      before do
        allow(Honeybadger).to receive(:notify)
      end

      it 'returns nil and notifies Honeybadger' do
        expect(described_class.title(cocina_object)).to be_nil
        expect(Honeybadger).to have_received(:notify).with(NoMethodError, context: { druid: 'druid:bc123df4567' })
      end
    end
  end

  describe '.folio_refresh_catalog_record_id' do
    let(:dro) { build(:dro) }

    def with_catalog_links(*catalog_links)
      dro.new(identification: dro.identification.new(catalogLinks: catalog_links))
    end

    it 'returns the HRID of the Folio catalog link marked to refresh' do
      cocina_object = with_catalog_links({ catalog: 'folio', catalogRecordId: 'a123', refresh: false },
                                         { catalog: 'folio', catalogRecordId: 'a456', refresh: true })

      expect(described_class.folio_refresh_catalog_record_id(cocina_object)).to eq 'a456'
    end

    it 'returns nil when no Folio catalog link is marked to refresh' do
      cocina_object = with_catalog_links({ catalog: 'folio', catalogRecordId: 'a123', refresh: false })

      expect(described_class.folio_refresh_catalog_record_id(cocina_object)).to be_nil
    end

    it 'returns nil for an APO' do
      expect(described_class.folio_refresh_catalog_record_id(build(:admin_policy))).to be_nil
    end
  end
end
