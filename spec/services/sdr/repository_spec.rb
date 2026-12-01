# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Sdr::Repository do
  let(:druid) { 'druid:bc123df4567' }
  let(:user_name) { 'test_user' }

  describe '#find' do
    context 'when the object is found' do
      let(:object_client) { instance_double(Dor::Services::Client::Object, find: cocina_object) }

      let(:cocina_object) { instance_double(Cocina::Models::DRO) }

      before do
        allow(Dor::Services::Client).to receive(:object).and_return(object_client)
      end

      it 'returns the object' do
        expect(described_class.find(druid:)).to eq(cocina_object)
        expect(Dor::Services::Client).to have_received(:object).with(druid)
      end
    end

    context 'when the object is not found' do
      before do
        allow(Dor::Services::Client).to receive(:object).and_raise(Dor::Services::Client::NotFoundResponse)
      end

      it 'raises' do
        expect { described_class.find(druid:) }.to raise_error(Sdr::Repository::NotFoundResponse)
      end
    end

    context 'when the stored cocina is invalid' do
      let(:object_client) { instance_double(Dor::Services::Client::Object) }
      let(:invalid_cocina_error) do
        Dor::Services::Client::InvalidCocinaError.new(
          response: instance_double(Faraday::Response),
          errors: [{ 'title' => 'Invalid cocina', 'detail' => 'unevaluated property bogus' }]
        )
      end

      before do
        allow(Dor::Services::Client).to receive(:object).and_return(object_client)
        allow(object_client).to receive(:find).and_raise(invalid_cocina_error)
      end

      it 'raises with the validation detail' do
        expect { described_class.find(druid:) }
          .to raise_error(Sdr::Repository::InvalidCocinaError, 'Invalid cocina (unevaluated property bogus)')
      end
    end
  end

  describe '.find_version' do
    let(:object_client) { instance_double(Dor::Services::Client::Object, version: version_client) }
    let(:version_client) { instance_double(Dor::Services::Client::ObjectVersion, find: found) }

    before do
      allow(Dor::Services::Client).to receive(:object).and_return(object_client)
    end

    context 'when the version is valid' do
      let(:found) { instance_double(Cocina::Models::DROWithMetadata) }

      it 'returns the cocina object' do
        expect(described_class.find_version(druid:, version: 2)).to eq(found)
        expect(Dor::Services::Client).to have_received(:object).with(druid)
        expect(version_client).to have_received(:find).with(2)
      end
    end

    context 'when the version is no longer valid' do
      let(:found) do
        Dor::Services::Client::InvalidCocina.new(externalIdentifier: druid, description: { title: 'not valid' },
                                                 error_message: 'title is not an array')
      end

      it 'returns an InvalidCocina without the error message' do
        expect(described_class.find_version(druid:, version: 2))
          .to eq(Sdr::Repository::InvalidCocina.new(
                   cocina_hash: { externalIdentifier: druid, description: { title: 'not valid' } }
                 ))
      end
    end

    context 'when the version is not found' do
      let(:found) { nil }

      before do
        allow(version_client).to receive(:find).and_raise(Dor::Services::Client::NotFoundResponse)
      end

      it 'raises' do
        expect { described_class.find_version(druid:, version: 2) }
          .to raise_error(Sdr::Repository::NotFoundResponse)
      end
    end

    context 'when retrieving the version fails' do
      let(:found) { nil }

      before do
        allow(version_client).to receive(:find).and_raise(Dor::Services::Client::Error, 'Bad gateway')
      end

      it 'raises' do
        expect { described_class.find_version(druid:, version: 2) }
          .to raise_error(Sdr::Repository::Error, 'Retrieving version failed: Bad gateway')
      end
    end
  end

  describe '#lock' do
    context 'when the object is found' do
      let(:object_client) { instance_double(Dor::Services::Client::Object, lock: 'abc123') }

      before do
        allow(Dor::Services::Client).to receive(:object).and_return(object_client)
      end

      it 'returns the lock' do
        expect(described_class.lock(druid:)).to eq('abc123')
        expect(Dor::Services::Client).to have_received(:object).with(druid)
      end
    end

    context 'when the object is not found' do
      before do
        allow(Dor::Services::Client).to receive(:object).and_raise(Dor::Services::Client::NotFoundResponse)
      end

      it 'raises' do
        expect { described_class.lock(druid:) }.to raise_error(Sdr::Repository::NotFoundResponse)
      end
    end
  end

  describe '.find_all' do
    let(:druids) { ['druid:bc123df4567', 'druid:cd234fg5678', 'druid:df345gh6789'] }
    let(:objects_client) { instance_double(Dor::Services::Client::Objects) }
    let(:cocina_objects) { druids.map { |id| build(:dro_with_metadata, id:) } }

    before do
      allow(Dor::Services::Client).to receive(:objects).and_return(objects_client)
      allow(objects_client).to receive(:find_all).and_return(cocina_objects.first(2), cocina_objects.last(1))
    end

    it 'finds the objects in slices, keyed by druid' do
      expect(described_class.find_all(druids:, slice_size: 2)).to eq(druids.zip(cocina_objects).to_h)
      expect(objects_client).to have_received(:find_all).with(druids: ['druid:bc123df4567', 'druid:cd234fg5678'])
      expect(objects_client).to have_received(:find_all).with(druids: ['druid:df345gh6789'])
    end
  end

  describe '#find_solr' do
    context 'when the object is found' do
      let(:solr_doc) { { 'id' => druid } }
      let(:object_client) { instance_double(Dor::Services::Client::Object, solr: solr_doc) }

      before do
        allow(Dor::Services::Client).to receive(:object).and_return(object_client)
      end

      it 'returns the Solr document' do
        expect(described_class.find_solr(druid:)).to eq(solr_doc)
        expect(Dor::Services::Client).to have_received(:object).with(druid)
        expect(object_client).to have_received(:solr).with(validate: false)
      end
    end

    context 'when the object is not found' do
      before do
        allow(Dor::Services::Client).to receive(:object).and_raise(Dor::Services::Client::NotFoundResponse)
      end

      it 'raises' do
        expect { described_class.find_solr(druid:) }.to raise_error(Sdr::Repository::NotFoundResponse)
      end
    end
  end

  describe '#update' do
    let(:cocina_object) { instance_double(Cocina::Models::DRO, externalIdentifier: druid) }

    let(:updated_cocina_object) { instance_double(Cocina::Models::DRO) }

    let(:object_client) { instance_double(Dor::Services::Client::Object, update: updated_cocina_object) }
    let(:description) { 'stuff changed' }

    before do
      allow(Dor::Services::Client).to receive(:object).with(druid).and_return(object_client)
    end

    context 'when successful' do
      it 'updates with SDR' do
        expect(described_class.update(cocina_object:, description:, user_name:)).to eq(updated_cocina_object)

        expect(object_client).to have_received(:update).with(params: cocina_object,
                                                             user_name:,
                                                             description:)
      end
    end

    context 'when update fails' do
      let(:objects_client) { instance_double(Dor::Services::Client::Objects) }

      before do
        allow(object_client).to receive(:update).and_raise(Dor::Services::Client::Error, 'Failed to update')
      end

      it 'raises' do
        expect { described_class.update(cocina_object:, user_name:) }.to raise_error(Sdr::Repository::Error)
      end
    end
  end

  describe '#register' do
    let(:request_cocina_object) { instance_double(Cocina::Models::RequestDRO) }
    let(:registered_cocina_object) { instance_double(Cocina::Models::DRO, externalIdentifier: druid) }

    let(:objects_client) { instance_double(Dor::Services::Client::Objects, register: registered_cocina_object) }
    let(:object_client) { instance_double(Dor::Services::Client::Object, workflow: workflow_client, administrative_tags: administrative_tags_client) }
    let(:administrative_tags_client) { instance_double(Dor::Services::Client::AdministrativeTags, create: nil) }
    let(:workflow_client) { instance_double(Dor::Services::Client::ObjectWorkflow, create: true) }

    let(:workflow_name) { 'goobiWF' }
    let(:tags) { %w[tag1 tag2] }

    before do
      allow(Dor::Services::Client).to receive_messages(objects: objects_client, object: object_client)
    end

    context 'when successful' do
      it 'registers with SDR, creates tags, and creates initial workflow' do
        expect(described_class.register(request_cocina_object:, user_name:, workflow_name:,
                                        tags:)).to eq(registered_cocina_object)

        expect(objects_client).to have_received(:register).with(params: request_cocina_object, user_name:)
        expect(Dor::Services::Client).to have_received(:object).with(druid)
        expect(administrative_tags_client).to have_received(:create)
          .with(tags: [*tags, "Registered By : #{user_name}"])
        expect(object_client).to have_received(:workflow).with('goobiWF')
        expect(workflow_client).to have_received(:create).with(version: '1')
      end
    end

    context 'when no tags are given' do
      it 'adds only the "Registered By" tag' do
        described_class.register(request_cocina_object:, user_name:, workflow_name:)

        expect(administrative_tags_client).to have_received(:create).with(tags: ["Registered By : #{user_name}"])
      end
    end

    context 'when the given tags already include a "Registered By" tag' do
      let(:tags) { ["Registered By : #{user_name}", 'tag1'] }

      it 'does not duplicate the tag' do
        described_class.register(request_cocina_object:, user_name:, workflow_name:, tags:)

        expect(administrative_tags_client).to have_received(:create)
          .with(tags: ["Registered By : #{user_name}", 'tag1'])
      end
    end

    context 'when no workflow_name is given' do
      it 'registers with SDR and creates registrationWF' do
        expect(described_class.register(request_cocina_object:, user_name:)).to eq(registered_cocina_object)

        expect(objects_client).to have_received(:register).with(params: request_cocina_object, user_name:)
        expect(object_client).to have_received(:workflow).with('registrationWF')
        expect(workflow_client).to have_received(:create).with(version: '1')
      end
    end

    context 'when registration fails' do
      before do
        allow(objects_client).to receive(:register).and_raise(Dor::Services::Client::Error, 'Failed to register')
      end

      it 'raises' do
        expect { described_class.register(request_cocina_object:, user_name:, workflow_name:) }.to raise_error(Sdr::Repository::Error)
      end
    end
  end

  describe '.source_id_exists?' do
    let(:source_id) { 'sul:1234' }
    let(:objects_client) { instance_double(Dor::Services::Client::Objects, find: true) }

    before do
      allow(Dor::Services::Client).to receive(:objects).and_return(objects_client)
    end

    context 'when an object with the source_id exists' do
      it 'returns true' do
        expect(described_class.source_id_exists?(source_id:)).to be true
        expect(objects_client).to have_received(:find).with(source_id:)
      end
    end

    context 'when no object with the source_id exists' do
      before { allow(objects_client).to receive(:find).and_raise(Dor::Services::Client::NotFoundResponse) }

      it 'returns false' do
        expect(described_class.source_id_exists?(source_id:)).to be false
      end
    end
  end

  describe '#accession' do
    let(:version_client) { instance_double(Dor::Services::Client::ObjectVersion, close: true) }
    let(:workflow_client) { instance_double(Dor::Services::Client::ObjectWorkflow, create: true) }
    let(:object_client) do
      instance_double(Dor::Services::Client::Object, version: version_client, workflow: workflow_client)
    end
    let(:type) { Cocina::Models::ObjectType.image }
    let(:file_sets) do
      [
        {
          type: Cocina::Models::FileSetType.image,
          externalIdentifier: 'https://cocina.sul.stanford.edu/fileSet/e43590ae-abf9-4a5c-88f2-a8627969dc23',
          label: 'Image 1',
          version: 1,
          structural: {
            contains: [
              {
                type: Cocina::Models::ObjectType.file,
                externalIdentifier: 'https://cocina.sul.stanford.edu/file/de24d694-2fe8-41a5-9113-ae6adf4506fd',
                label: 'Image 1 file',
                filename: 'image1.tif',
                version: 1,
                hasMessageDigests: [],
                access: { view: 'world', download: 'world' },
                administrative: { publish: true, sdrPreserve: true, shelve: true }
              }
            ]
          }
        }
      ]
    end
    let(:cocina_object) do
      build(:dro, id: druid, type:, version: 2)
        .new(access: { view: 'world', download: 'world' }, structural: { contains: file_sets })
    end
    let(:staged_files) { true }

    before do
      allow(Dor::Services::Client).to receive(:object).with(druid).and_return(object_client)
      allow(StagingSupport).to receive(:staged_files?).with(druid:).and_return(staged_files)
      allow(StagingSupport).to receive(:ensure_staging_folder)
      allow(StagingSupport).to receive(:move_to_assembly)
    end

    context 'when the object has files' do
      it 'ensures the staging folder, creates an assemblyWF, and returns its name' do
        expect(described_class.accession(cocina_object:, user_name:)).to eq 'assemblyWF'

        expect(StagingSupport).to have_received(:ensure_staging_folder).with(cocina_object:)
        expect(StagingSupport).not_to have_received(:move_to_assembly)
        expect(object_client).to have_received(:workflow).with('assemblyWF')
        expect(workflow_client).to have_received(:create).with(version: 2, lane_id: 'high', context: nil)
        expect(version_client).not_to have_received(:close)
      end
    end

    context 'when the object has files but none are staged' do
      let(:staged_files) { false }

      it 'creates an assemblyWF' do
        described_class.accession(cocina_object:, user_name:)

        expect(object_client).to have_received(:workflow).with('assemblyWF')
        expect(version_client).not_to have_received(:close)
      end
    end

    context 'when the object has files and a context is given' do
      it 'creates an assemblyWF with the context' do
        described_class.accession(cocina_object:, user_name:, context: { runOCR: true })

        expect(workflow_client).to have_received(:create).with(version: 2, lane_id: 'high', context: { runOCR: true })
      end
    end

    context 'when the object has no files and the context requests a new user version' do
      let(:file_sets) { [] }

      it 'closes the version with the new user version mode' do
        described_class.accession(cocina_object:, user_name:, context: { runOCR: true, userVersions: 'new' })

        expect(version_client).to have_received(:close).with(user_name:, lane_id: 'high', user_versions: 'new')
      end
    end

    context 'when the object has no files' do
      let(:file_sets) { [] }

      it 'closes the version to initiate accessioning and returns nil' do
        expect(described_class.accession(cocina_object:, user_name:)).to be_nil

        expect(version_client).to have_received(:close).with(user_name:, lane_id: 'high', user_versions: nil)
        expect(object_client).not_to have_received(:workflow)
        expect(StagingSupport).not_to have_received(:ensure_staging_folder)
      end
    end

    context 'when the object is geo and there are files in staging' do
      let(:type) { Cocina::Models::ObjectType.geo }

      it 'moves the staged files to the assembly location and creates a gisAssemblyWF' do
        expect(described_class.accession(cocina_object:, user_name:)).to eq 'gisAssemblyWF'

        expect(StagingSupport).to have_received(:move_to_assembly).with(druid:)
        expect(object_client).to have_received(:workflow).with('gisAssemblyWF')
        expect(workflow_client).to have_received(:create).with(version: 2, lane_id: 'high', context: nil)
      end
    end

    context 'when the object is a web archive seed without files' do
      let(:type) { Cocina::Models::ObjectType.webarchive_seed }
      let(:file_sets) { [] }
      let(:staged_files) { false }

      it 'moves staged files to assembly, ensures the staging folder, and creates a wasSeedPreassemblyWF' do
        expect(described_class.accession(cocina_object:, user_name:)).to eq 'wasSeedPreassemblyWF'

        expect(StagingSupport).to have_received(:move_to_assembly).with(druid:)
        expect(StagingSupport).to have_received(:ensure_staging_folder).with(cocina_object:)
        expect(object_client).to have_received(:workflow).with('wasSeedPreassemblyWF')
        expect(workflow_client).to have_received(:create).with(version: 2, lane_id: 'high', context: nil)
        expect(version_client).not_to have_received(:close)
      end
    end

    context 'when the object is a web archive seed with files but none staged' do
      let(:type) { Cocina::Models::ObjectType.webarchive_seed }
      let(:staged_files) { false }

      it 'creates a wasSeedPreassemblyWF' do
        described_class.accession(cocina_object:, user_name:)

        expect(object_client).to have_received(:workflow).with('wasSeedPreassemblyWF')
        expect(workflow_client).to have_received(:create).with(version: 2, lane_id: 'high', context: nil)
        expect(version_client).not_to have_received(:close)
      end
    end

    context 'when the object is geo and there are no files in staging' do
      let(:type) { Cocina::Models::ObjectType.geo }
      let(:staged_files) { false }

      it 'closes the version to initiate accessioning' do
        described_class.accession(cocina_object:, user_name:)

        expect(version_client).to have_received(:close).with(user_name:, lane_id: 'high', user_versions: nil)
        expect(object_client).not_to have_received(:workflow)
      end
    end

    context 'when the object is an APO' do
      let(:cocina_object) { build(:admin_policy, id: druid, version: 2) }

      it 'closes the version to initiate accessioning without checking staging' do
        described_class.accession(cocina_object:, user_name:)

        expect(version_client).to have_received(:close).with(user_name:, lane_id: 'high', user_versions: nil)
        expect(object_client).not_to have_received(:workflow)
        expect(StagingSupport).not_to have_received(:staged_files?)
      end
    end

    context 'when a lane_id is given' do
      it 'creates the workflow with the given lane_id' do
        described_class.accession(cocina_object:, user_name:, lane_id: 'low')

        expect(workflow_client).to have_received(:create).with(version: 2, lane_id: 'low', context: nil)
      end
    end

    context 'when accessioning fails' do
      before do
        allow(workflow_client).to receive(:create).and_raise(Dor::Services::Client::Error, 'Failed to create')
      end

      it 'raises' do
        expect { described_class.accession(cocina_object:, user_name:) }.to raise_error(Sdr::Repository::Error)
      end
    end
  end

  describe '#publish' do
    let(:object_client) { instance_double(Dor::Services::Client::Object, publish: 'https://sdr.stanford.edu/job/1') }

    before do
      allow(Dor::Services::Client).to receive(:object).with(druid).and_return(object_client)
    end

    context 'when no lane_id is given' do
      it 'publishes without a lane_id' do
        described_class.publish(druid:)

        expect(object_client).to have_received(:publish).with(lane_id: nil)
      end
    end

    context 'when a lane_id is given' do
      it 'publishes with the given lane_id' do
        described_class.publish(druid:, lane_id: 'low')

        expect(object_client).to have_received(:publish).with(lane_id: 'low')
      end
    end

    context 'when publishing fails' do
      before do
        allow(object_client).to receive(:publish).and_raise(Dor::Services::Client::Error, 'Failed to publish')
      end

      it 'raises' do
        expect { described_class.publish(druid:) }.to raise_error(Sdr::Repository::Error)
      end
    end
  end

  describe '#create_release_tag' do
    let(:release_tags_client) { instance_double(Dor::Services::Client::ReleaseTags, create: true) }
    let(:object_client) { instance_double(Dor::Services::Client::Object, release_tags: release_tags_client) }
    let(:release_target) { 'Searchworks' }

    before do
      allow(Dor::Services::Client).to receive(:object).with(druid).and_return(object_client)
    end

    context 'when successful' do
      it 'creates a release tag' do
        described_class.create_release_tag(druid:, user_name:, release_target:, release: true)

        expect(Dor::Services::Client).to have_received(:object).with(druid)
        expect(release_tags_client).to have_received(:create) do |tag:, lane_id:|
          expect(tag.who).to eq(user_name)
          expect(tag.what).to eq('self')
          expect(tag.to).to eq(release_target)
          expect(tag.release).to be(true)
          expect(lane_id).to eq('high')
        end
      end
    end

    context 'when release_what, lane_id, and date are given' do
      it 'creates a release tag with the given release_what, lane_id, and date' do
        described_class.create_release_tag(druid:, user_name:, release_target:, release: false,
                                           release_what: 'collection', lane_id: 'low',
                                           date: Time.utc(2026, 1, 2, 3, 4, 5))

        expect(release_tags_client).to have_received(:create) do |tag:, lane_id:|
          expect(tag.what).to eq('collection')
          expect(tag.release).to be(false)
          expect(tag.date).to eq(DateTime.parse('2026-01-02T03:04:05Z'))
          expect(lane_id).to eq('low')
        end
      end
    end

    context 'when release_target is nil' do
      it 'creates a release tag with a blank to' do
        described_class.create_release_tag(druid:, user_name:, release_target: nil, release: false)

        expect(release_tags_client).to have_received(:create) do |tag:, lane_id:|
          expect(tag.to).to eq('')
          expect(lane_id).to eq('high')
        end
      end
    end

    context 'when creating the release tag fails' do
      before do
        allow(release_tags_client).to receive(:create).and_raise(Dor::Services::Client::Error, 'Failed to create tag')
      end

      it 'raises' do
        expect do
          described_class.create_release_tag(druid:, user_name:, release_target:, release: true)
        end.to raise_error(Sdr::Repository::Error)
      end
    end
  end

  describe '#release_tags' do
    context 'when the object is found' do
      let(:release_tags) { [instance_double(Dor::Services::Client::ReleaseTag)] }
      let(:release_tags_client) { instance_double(Dor::Services::Client::ReleaseTags, list: release_tags) }
      let(:object_client) { instance_double(Dor::Services::Client::Object, release_tags: release_tags_client) }

      before do
        allow(Dor::Services::Client).to receive(:object).and_return(object_client)
      end

      it 'returns the release tags' do
        expect(described_class.release_tags(druid:)).to eq(release_tags)
        expect(Dor::Services::Client).to have_received(:object).with(druid)
        expect(release_tags_client).to have_received(:list).with(public: true)
      end

      it 'returns only the object tags when not public' do
        expect(described_class.release_tags(druid:, public: false)).to eq(release_tags)
        expect(release_tags_client).to have_received(:list).with(public: false)
      end
    end

    context 'when the object is not found' do
      before do
        allow(Dor::Services::Client).to receive(:object).and_raise(Dor::Services::Client::NotFoundResponse)
      end

      it 'raises' do
        expect { described_class.release_tags(druid:) }.to raise_error(Sdr::Repository::NotFoundResponse)
      end
    end
  end
end
