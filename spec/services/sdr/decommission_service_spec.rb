# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Sdr::DecommissionService do
  subject(:decommission) { described_class.call(druid:, jira_ticket: 'SDRO-123', user_name: 'testuser') }

  let(:druid) { 'druid:bc123df4567' }
  let(:cocina_object) do
    build(:dro_with_metadata, id: druid, version: 2, collection_ids: ['druid:hj185xx2222'])
      .new(access: { view: 'stanford', download: 'stanford',
                     embargo: { releaseDate: '2040-01-01T00:00:00Z', view: 'world', download: 'world' } },
           structural: { contains: [file_set], isMemberOf: ['druid:hj185xx2222'] })
  end
  let(:file_set) do
    {
      type: Cocina::Models::FileSetType.file, externalIdentifier: "#{druid}_1", label: 'File 1', version: 2,
      structural: {
        contains: [{ type: Cocina::Models::ObjectType.file, externalIdentifier: "#{druid}_1/file1.txt",
                     label: 'file1.txt', filename: 'file1.txt', version: 2, hasMessageDigests: [],
                     access: { view: 'stanford', download: 'stanford' },
                     administrative: { publish: true, sdrPreserve: true, shelve: true } }]
      }
    }
  end
  let(:opened_cocina_object) { cocina_object.new(version: 3) }
  let(:license) { 'https://www.gnu.org/licenses/agpl.txt' }
  # The Graveyard APO's defaults, applied by DSA.
  let(:defaulted_cocina_object) do
    opened_cocina_object.new(access: { view: 'dark', download: 'none', license: },
                             administrative: { hasAdminPolicy: Settings.graveyard_apo_druid },
                             structural: { contains: [], isMemberOf: [] })
  end
  let(:version_status) do
    instance_double(Dor::Services::Client::ObjectVersion::VersionStatus, open?: false, openable?: true,
                                                                         closed?: true, version: 2)
  end
  let(:version_client) do
    instance_double(Dor::Services::Client::ObjectVersion, status: version_status, open: opened_cocina_object,
                                                          close: 'closed')
  end
  let(:tags_client) { instance_double(Dor::Services::Client::AdministrativeTags, create: nil) }
  let(:release_tags) do
    [
      Dor::Services::Client::ReleaseTag.new(to: 'Searchworks', release: true, what: 'self', who: 'someone',
                                            date: '2024-01-01T00:00:00Z'),
      Dor::Services::Client::ReleaseTag.new(to: 'Earthworks', release: false, what: 'self', who: 'someone',
                                            date: '2024-01-01T00:00:00Z'),
      Dor::Services::Client::ReleaseTag.new(to: 'PURL sitemap', release: true, what: 'collection', who: 'someone',
                                            date: '2024-01-01T00:00:00Z')
    ]
  end
  let(:release_tags_client) { instance_double(Dor::Services::Client::ReleaseTags, list: release_tags, create: nil) }
  let(:object_client) do
    instance_double(Dor::Services::Client::Object, version: version_client, administrative_tags: tags_client,
                                                   release_tags: release_tags_client, update: nil,
                                                   apply_admin_policy_defaults: nil)
  end

  before do
    allow(Dor::Services::Client).to receive(:object).with(druid).and_return(object_client)
    allow(object_client).to receive(:find).and_return(cocina_object, defaulted_cocina_object)
  end

  context 'when the item can be decommissioned' do
    let!(:mutable_content) { create(:content, :mutable, druid:) }
    let!(:immutable_content) { create(:content, druid:) }

    it 'tags, versions, withdraws releases, empties, darkens, and deposits the item' do
      expect(decommission).to be true

      expect(tags_client).to have_received(:create).with(tags: ['Ticket : SDRO-123'])
      expect(version_client).to have_received(:open).with(description: 'Decommissioned per SDRO-123',
                                                          opening_user_name: 'testuser')
      expect(release_tags_client).to have_received(:list).with(public: true)
      expect(release_tags_client).to have_received(:create).twice
      expect(release_tags_client).to have_received(:create)
        .with(tag: having_attributes(to: 'Searchworks', release: false, what: 'self', who: 'testuser'),
              lane_id: 'default')
      expect(release_tags_client).to have_received(:create)
        .with(tag: having_attributes(to: 'PURL sitemap', release: false, what: 'self', who: 'testuser'),
              lane_id: 'default')
      expect(object_client).to have_received(:update).once
      expect(object_client).to have_received(:update)
        .with(params: having_attributes(
          version: 3,
          access: having_attributes(view: 'dark', download: 'none', embargo: nil),
          administrative: having_attributes(hasAdminPolicy: Settings.graveyard_apo_druid),
          structural: having_attributes(contains: [], isMemberOf: [])
        ), description: 'Decommissioned per SDRO-123', user_name: 'testuser')
      expect(object_client).to have_received(:apply_admin_policy_defaults)
      expect(version_client).to have_received(:close).with(user_name: 'testuser', lane_id: 'default')
      expect(Content.exists?(mutable_content.id)).to be false
      expect(Content.exists?(immutable_content.id)).to be true
    end
  end

  context 'when the Graveyard APO defaults are not dark' do
    let(:defaulted_cocina_object) do
      opened_cocina_object.new(access: { view: 'world', download: 'world', license: },
                               administrative: { hasAdminPolicy: Settings.graveyard_apo_druid },
                               structural: { contains: [], isMemberOf: [] })
    end

    it 'makes the item dark again, keeping the defaults license' do
      decommission

      expect(object_client).to have_received(:update).twice
      expect(object_client).to have_received(:update)
        .with(params: having_attributes(access: having_attributes(view: 'dark', download: 'none', license:)),
              description: 'Decommissioned per SDRO-123', user_name: 'testuser')
    end
  end

  context 'when the item is already governed by the Graveyard APO' do
    let(:cocina_object) do
      build(:dro_with_metadata, id: druid, version: 2, admin_policy_id: Settings.graveyard_apo_druid)
    end

    it 'returns false without changing the item' do
      expect(decommission).to be false

      expect(tags_client).not_to have_received(:create)
      expect(version_client).not_to have_received(:open)
      expect(version_client).not_to have_received(:close)
    end
  end

  context 'when the object is a virtual object' do
    let(:cocina_object) do
      build(:dro_with_metadata, id: druid, version: 2)
        .new(structural: { hasMemberOrders: [{ members: ['druid:hj185xx2222'] }] })
    end

    it 'raises without changing the object' do
      expect { decommission }.to raise_error(described_class::NotItemError, 'Only items can be decommissioned.')
      expect(version_client).not_to have_received(:open)
    end
  end

  context 'when the object is a collection' do
    let(:cocina_object) { build(:collection_with_metadata, id: druid) }
    let(:defaulted_cocina_object) { cocina_object }

    it 'raises' do
      expect { decommission }.to raise_error(described_class::NotItemError)
    end
  end

  context 'when the item has never been deposited' do
    let(:version_status) do
      instance_double(Dor::Services::Client::ObjectVersion::VersionStatus, open?: true, openable?: false,
                                                                           closed?: false, version: 1)
    end

    it 'raises without changing the item' do
      expect { decommission }.to raise_error(described_class::NeverDepositedError,
                                             'This item has never been deposited. Purge it instead.')
      expect(tags_client).not_to have_received(:create)
    end
  end

  context 'when the item has a draft' do
    let(:version_status) do
      instance_double(Dor::Services::Client::ObjectVersion::VersionStatus, open?: true, openable?: false,
                                                                           closed?: false, version: 2)
    end

    it 'raises without changing the item' do
      expect { decommission }.to raise_error(described_class::DraftError)
      expect(tags_client).not_to have_received(:create)
    end
  end

  context 'when the item has an active workflow' do
    let(:version_status) do
      instance_double(Dor::Services::Client::ObjectVersion::VersionStatus, open?: false, openable?: false,
                                                                           closed?: true, version: 2)
    end

    it 'raises without changing the item' do
      expect { decommission }.to raise_error(described_class::ActiveWorkflowError)
      expect(tags_client).not_to have_received(:create)
    end
  end

  context 'when the content is busy' do
    before do
      create(:content, :mutable, druid:, staging_state: 'staging')
    end

    it 'raises without changing the item' do
      expect { decommission }.to raise_error(described_class::ContentBusyError)
      expect(tags_client).not_to have_received(:create)
    end
  end

  context 'when updating SDR fails' do
    before do
      allow(tags_client).to receive(:create).and_raise(Dor::Services::Client::Error, 'Oops')
    end

    it 'raises an error' do
      expect { decommission }
        .to raise_error(described_class::Error, 'Decommissioning failed: Adding administrative tags failed: Oops')
    end
  end
end
