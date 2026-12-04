# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Sdr::WorkflowService do
  let(:druid) { 'druid:bc123cd4567' }
  let(:object_client) { instance_double(Dor::Services::Client::Object) }

  before do
    allow(Dor::Services::Client).to receive(:object).and_return(object_client)
  end

  describe '.milestones' do
    let(:milestones_client) { instance_double(Dor::Services::Client::Milestones, list: milestones) }
    let(:milestones) { [{ milestone: 'accessioned', at: Time.zone.parse('2026-01-01'), version: '1' }] }

    before do
      allow(object_client).to receive(:milestones).and_return(milestones_client)
    end

    it 'returns the milestones' do
      expect(described_class.milestones(druid:)).to eq(milestones)
      expect(Dor::Services::Client).to have_received(:object).with(druid)
    end
  end

  describe '#workflows_for' do
    subject(:service) { described_class.workflows_for(druid:) }

    let(:xml) do
      <<~XML
        <workflows objectId="druid:bc123cd4567">
          <workflow objectId="druid:bc123cd4567" id="accessionWF">
            <process version="1" priority="0" note="" lifecycle="submitted" laneId="default" elapsed="" attempts="0" datetime="2019-01-28T20:41:12+00:00" status="completed" name="start-accession"/>
            <process version="1" priority="0" note="common-accessioning-stage-a.stanford.edu" lifecycle="described" laneId="default" elapsed="0.258" attempts="0" datetime="2019-01-28T20:41:12+00:00" status="completed" name="descriptive-metadata"/>
            <process version="1" priority="0" note="common-accessioning-stage-b.stanford.edu" lifecycle="" laneId="default" elapsed="0.188" attempts="0" datetime="2019-01-28T20:41:12+00:00" status="completed" name="rights-metadata"/>
            <process version="1" priority="0" note="common-accessioning-stage-b.stanford.edu" lifecycle="" laneId="default" elapsed="0.255" attempts="0" datetime="2019-01-28T20:41:12+00:00" status="completed" name="content-metadata"/>
            <process version="1" priority="0" note="common-accessioning-stage-b.stanford.edu" lifecycle="" laneId="default" elapsed="0.948" attempts="0" datetime="2019-01-28T20:41:12+00:00" status="completed" name="technical-metadata"/>
            <process version="1" priority="0" note="common-accessioning-stage-b.stanford.edu" lifecycle="" laneId="default" elapsed="0.15" attempts="0" datetime="2019-01-28T20:41:12+00:00" status="completed" name="remediate-object"/>
            <process version="1" priority="0" note="common-accessioning-stage-b.stanford.edu" lifecycle="" laneId="default" elapsed="0.479" attempts="0" datetime="2019-01-28T20:41:12+00:00" status="completed" name="shelve"/>
            <process version="1" priority="0" note="common-accessioning-stage-b.stanford.edu" lifecycle="published" laneId="default" elapsed="1.188" attempts="0" datetime="2019-01-28T20:41:12+00:00" status="completed" name="publish"/>
            <process version="1" priority="0" note="common-accessioning-stage-b.stanford.edu" lifecycle="" laneId="default" elapsed="0.251" attempts="0" datetime="2019-01-28T20:41:12+00:00" status="completed" name="provenance-metadata"/>
            <process version="1" priority="0" note="common-accessioning-stage-b.stanford.edu" lifecycle="" laneId="default" elapsed="2.257" attempts="0" datetime="2019-01-28T20:41:12+00:00" status="completed" name="sdr-ingest-transfer"/>
            <process version="1" priority="0" note="preservationIngestWF completed on preservation-robots1-stage.stanford.edu" lifecycle="deposited" laneId="default" elapsed="1.0" attempts="0" datetime="2019-01-28T20:41:12+00:00" status="completed" name="sdr-ingest-received"/>
            <process version="1" priority="0" note="common-accessioning-stage-b.stanford.edu" lifecycle="" laneId="default" elapsed="0.246" attempts="0" datetime="2019-01-28T20:41:12+00:00" status="completed" name="reset-workspace"/>
            <process version="1" priority="0" note="common-accessioning-stage-a.stanford.edu" lifecycle="accessioned" laneId="default" elapsed="1.196" attempts="0" datetime="2019-01-28T20:41:12+00:00" status="completed" name="end-accession"/>
          </workflow>
          <workflow objectId="druid:bc123cd4567" id="assemblyWF">
            <process version="1" priority="0" note="" lifecycle="pipelined" laneId="default" elapsed="" attempts="0" datetime="2019-01-28T20:40:18+00:00" status="completed" name="start-assembly"/>
            <process version="1" priority="0" note="" lifecycle="" laneId="default" elapsed="" attempts="0" datetime="2019-01-28T20:40:18+00:00" status="skipped" name="jp2-create"/>
            <process version="1" priority="0" note="sul-robots1-test.stanford.edu" lifecycle="" laneId="default" elapsed="0.25" attempts="0" datetime="2019-01-28T20:40:18+00:00" status="completed" name="checksum-compute"/>
            <process version="1" priority="0" note="sul-robots1-test.stanford.edu" lifecycle="" laneId="default" elapsed="0.306" attempts="0" datetime="2019-01-28T20:40:18+00:00" status="completed" name="exif-collect"/>
            <process version="1" priority="0" note="sul-robots2-test.stanford.edu" lifecycle="" laneId="default" elapsed="0.736" attempts="0" datetime="2019-01-28T20:40:18+00:00" status="completed" name="accessioning-initiate"/>
            <process version="2" priority="0" note="" lifecycle="" laneId="default" elapsed="" attempts="0" datetime="2019-01-29T22:51:09+00:00" status="completed" name="start-assembly"/>
            <process version="2" priority="0" note="contentMetadata.xml exists" lifecycle="" laneId="default" elapsed="0.278" attempts="0" datetime="2019-01-29T22:51:09+00:00" status="skipped" name="content-metadata-create"/>
            <process version="2" priority="0" note="" lifecycle="" laneId="default" elapsed="0.0" attempts="0" datetime="2019-01-29T22:51:09+00:00" status="error" name="jp2-create"/>
            <process version="2" priority="0" note="" lifecycle="" laneId="default" elapsed="0.0" attempts="0" datetime="2019-01-29T22:51:09+00:00" status="queued" name="checksum-compute"/>
            <process version="2" priority="0" note="" lifecycle="" laneId="default" elapsed="0.0" attempts="0" datetime="2019-01-29T22:51:09+00:00" status="queued" name="exif-collect"/>
            <process version="2" priority="0" note="" lifecycle="" laneId="default" elapsed="0.0" attempts="0" datetime="2019-01-29T22:51:09+00:00" status="queued" name="accessioning-initiate"/>
          </workflow>
        </workflows>
      XML
    end

    before do
      allow(object_client).to receive(:workflows).and_return(Dor::Services::Response::Workflows.new(xml: Nokogiri::XML(xml)))
    end

    it 'returns two workflow response objects' do
      expect(service.first.workflow_name).to eq('accessionWF')
      expect(service.first).to be_complete
      expect(service.first.error_count).to be_zero
      expect(service.second.workflow_name).to eq('assemblyWF')
      expect(service.second).not_to be_complete
      expect(service.second.error_count).to eq(1)
    end
  end

  describe '.assembly_stopped_with_error?' do
    subject(:stopped) { described_class.assembly_stopped_with_error?(druid:, version: 2) }

    let(:workflow_name) { 'gisAssemblyWF' }
    let(:error_version) { 2 }
    let(:other_status) { 'waiting' }
    let(:xml) do
      <<~XML
        <workflows objectId="druid:bc123cd4567">
          <workflow objectId="druid:bc123cd4567" id="#{workflow_name}">
            <process version="1" status="completed" name="start-gis-assembly-workflow"/>
            <process version="2" status="completed" name="start-gis-assembly-workflow"/>
            <process version="#{error_version}" status="error" name="extract-boundingbox"/>
          </workflow>
          <workflow objectId="druid:bc123cd4567" id="ocrWF">
            <process version="2" status="#{other_status}" name="end-ocr"/>
          </workflow>
        </workflows>
      XML
    end

    before do
      allow(object_client).to receive(:workflows).and_return(Dor::Services::Response::Workflows.new(xml: Nokogiri::XML(xml)))
    end

    context 'when an assembly workflow has a process in error and nothing is queued or started' do
      it { is_expected.to be true }
    end

    context 'when the process in error is in gisDerivativeWF' do
      let(:workflow_name) { 'gisDerivativeWF' }

      it { is_expected.to be true }
    end

    context 'when another process is queued' do
      let(:other_status) { 'queued' }

      it { is_expected.to be false }
    end

    context 'when another process is started' do
      let(:other_status) { 'started' }

      it { is_expected.to be false }
    end

    context 'when the process in error is not in an assembly workflow' do
      let(:workflow_name) { 'accessionWF' }

      it { is_expected.to be false }
    end

    context 'when the process in error is for another version' do
      let(:error_version) { 1 }

      it { is_expected.to be false }
    end
  end

  describe '.process_errors' do
    let(:druids) { ['druid:bc123df4567', 'druid:cd234fg5678', 'druid:df345gh6789'] }
    let(:objects_client) { instance_double(Dor::Services::Client::Objects) }
    let(:first_errors) { [build(:workflow_error)] }
    let(:last_errors) { [build(:workflow_error, workflowName: 'ocrWF', process: 'fetch-files', errorMessage: nil)] }

    before do
      allow(Dor::Services::Client).to receive(:objects).and_return(objects_client)
      allow(objects_client).to receive(:workflow_errors)
        .and_return({ 'druid:bc123df4567' => first_errors, 'druid:cd234fg5678' => [] },
                    { 'druid:df345gh6789' => last_errors })
    end

    it 'retrieves the Processes in error in slices' do
      expect(described_class.process_errors(druids:, slice_size: 2))
        .to eq('druid:bc123df4567' => first_errors, 'druid:cd234fg5678' => [], 'druid:df345gh6789' => last_errors)
      expect(objects_client).to have_received(:workflow_errors)
        .with(object_ids: ['druid:bc123df4567', 'druid:cd234fg5678'])
      expect(objects_client).to have_received(:workflow_errors).with(object_ids: ['druid:df345gh6789'])
    end

    context 'when the objects client fails' do
      before do
        allow(objects_client).to receive(:workflow_errors).and_raise(Dor::Services::Client::Error, 'Oops')
      end

      it 'raises a workflow service error' do
        expect { described_class.process_errors(druids:) }
          .to raise_error(Sdr::WorkflowService::Error, 'Retrieving Processes in error failed: Oops')
      end
    end
  end

  describe '.process_errors_for' do
    let(:objects_client) { instance_double(Dor::Services::Client::Objects) }
    let(:process_errors) { [build(:workflow_error)] }

    before do
      allow(Dor::Services::Client).to receive(:objects).and_return(objects_client)
      allow(objects_client).to receive(:workflow_errors).and_return({ druid => process_errors })
    end

    it "returns the object's Processes in error" do
      expect(described_class.process_errors_for(druid:)).to eq(process_errors)
      expect(objects_client).to have_received(:workflow_errors).with(object_ids: [druid])
    end
  end

  describe '.process_error_summary' do
    it 'joins the workflow, process, and message' do
      expect(described_class.process_error_summary(build(:workflow_error)))
        .to eq('accessionWF:shelve:Error: shelving failed')
    end

    context 'when there is no message' do
      it 'omits the message' do
        expect(described_class.process_error_summary(build(:workflow_error, errorMessage: nil)))
          .to eq('accessionWF:shelve')
      end
    end
  end

  describe '.unfinished?' do
    subject(:unfinished) { described_class.unfinished?(druid:, version: 3) }

    let(:xml) do
      <<~XML
        <workflows objectId="druid:bc123cd4567">
          <workflow objectId="druid:bc123cd4567" id="accessionWF">
            <process version="2" status="waiting" name="shelve"/>
          </workflow>
          <workflow objectId="druid:bc123cd4567" id="ocrWF">
            <process version="3" status="completed" name="start-ocr"/>
            <process version="3" status="skipped" name="fetch-files"/>
            #{version_three_process}
          </workflow>
        </workflows>
      XML
    end
    let(:version_three_process) { '' }

    before do
      allow(object_client).to receive(:workflows).and_return(Dor::Services::Response::Workflows.new(xml: Nokogiri::XML(xml)))
    end

    context "when every Process for the version is completed or skipped, though an earlier version's is not" do
      it { is_expected.to be false }
    end

    context 'when a Process for the version is waiting' do
      let(:version_three_process) { '<process version="3" status="waiting" name="end-ocr"/>' }

      it { is_expected.to be true }
    end

    context 'when a Process for the version is in error' do
      let(:version_three_process) { '<process version="3" status="error" name="end-ocr"/>' }

      it { is_expected.to be true }
    end
  end

  describe '#accessioned?' do
    let(:milestones_client) { instance_double(Dor::Services::Client::Milestones) }

    before do
      allow(object_client).to receive(:milestones).and_return(milestones_client)
      allow(milestones_client).to receive(:date).with(milestone_name: 'accessioned').and_return(accessioned_date)
    end

    context 'when the accessioned lifecycle exists' do
      let(:accessioned_date) { '2022-04-20 21:55:25 +0000' }

      it 'returns true' do
        expect(described_class.accessioned?(druid:)).to be true
      end
    end

    context 'when the accessioned lifecycle does not exist' do
      let(:accessioned_date) { nil }

      it 'returns false' do
        expect(described_class.accessioned?(druid:)).to be false
      end
    end
  end

  describe '#submitted' do
    let(:milestones_client) { instance_double(Dor::Services::Client::Milestones) }

    before do
      allow(object_client).to receive(:milestones).and_return(milestones_client)
      allow(milestones_client).to receive(:date).with(milestone_name: 'submitted').and_return(submitted_date)
    end

    context 'when the submitted lifecycle exists' do
      let(:submitted_date) { '2022-04-20 21:55:25 +0000' }

      it 'returns true' do
        expect(described_class.submitted?(druid:)).to be true
      end
    end

    context 'when the submitted lifecycle does not exist' do
      let(:submitted_date) { nil }

      it 'returns false' do
        expect(described_class.submitted?(druid:)).to be false
      end
    end
  end

  describe '#published' do
    let(:milestones_client) { instance_double(Dor::Services::Client::Milestones) }

    before do
      allow(object_client).to receive(:milestones).and_return(milestones_client)
      allow(milestones_client).to receive(:date).with(milestone_name: 'published').and_return(published_date)
    end

    context 'when the published lifecycle exists' do
      let(:published_date) { '2022-04-20 21:55:25 +0000' }

      it 'returns true' do
        expect(described_class.published?(druid:)).to be true
      end
    end

    context 'when the published lifecycle does not exist' do
      let(:published_date) { nil }

      it 'returns false' do
        expect(described_class.published?(druid:)).to be false
      end
    end
  end

  describe '#workflow_active?' do
    let(:version) { 2 }
    let(:wf_name) { 'assemblyWF' }
    let(:workflow_client) { instance_double(Dor::Services::Client::ObjectWorkflow, find: fake_workflow) }
    let(:fake_workflow) { instance_double(Dor::Services::Response::Workflow, active_for?: active_for) }

    before do
      allow(object_client).to receive(:workflow).with(wf_name).and_return(workflow_client)
    end

    context 'when not active' do
      let(:active_for) { false }

      it 'returns false' do
        expect(described_class.workflow_active?(druid:, version:, wf_name:)).to be false
      end
    end

    context 'when active' do
      let(:active_for) { true }

      it 'returns true' do
        expect(described_class.workflow_active?(druid:, version:, wf_name:)).to be true
      end
    end
  end
end
