# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ObjectStatusPresenter do
  subject(:presenter) do
    described_class.new(druid:, process_errors:, version_service:, content:, initiating:, deposit_errors:)
  end

  let(:druid) { 'druid:bc123df4567' }
  let(:process_errors) { [] }

  let(:version_service) do
    version_service_double(assembling?: assembling, accessioning?: accessioning, closed?: closed, editable?: editable,
                           version:)
  end
  let(:version) { 1 }
  let(:closed) { false }
  let(:editable) { false }
  let(:assembling) { false }
  let(:accessioning) { false }
  let(:content) { nil }
  let(:initiating) { false }
  let(:deposit_errors) { [] }

  describe '#status' do
    context 'when the first version is open' do
      it 'returns registered' do
        expect(presenter.status).to eq(:registered)
      end
    end

    context 'when a later version is open' do
      let(:version) { 2 }

      it 'returns draft' do
        expect(presenter.status).to eq(:draft)
      end
    end

    context 'when the content is staging' do
      let(:content) { build(:content, staging_state: 'staging') }

      it 'returns staging' do
        expect(presenter.status).to eq(:staging)
      end
    end

    context 'when initiating' do
      let(:initiating) { true }
      let(:closed) { true }

      it 'returns initiating' do
        expect(presenter.status).to eq(:initiating)
      end
    end

    context 'when initiating and the content is staging' do
      let(:initiating) { true }
      let(:content) { build(:content, staging_state: 'staging') }

      it 'returns staging' do
        expect(presenter.status).to eq(:staging)
      end
    end

    context 'when the content failed staging' do
      let(:content) { build(:content, staging_state: 'staging_failed') }

      it 'returns staging_failed' do
        expect(presenter.status).to eq(:staging_failed)
      end
    end

    context 'when the content failed staging and there are Processes in error' do
      let(:content) { build(:content, staging_state: 'staging_failed') }
      let(:process_errors) { [build(:workflow_error, process: 'end-accession', errorMessage: 'Object cannot be OCRd')] }

      it 'returns staging_failed' do
        expect(presenter.status).to eq(:staging_failed)
      end
    end

    context 'when the content is staging and there are Processes in error' do
      let(:content) { build(:content, staging_state: 'staging') }
      let(:process_errors) { [build(:workflow_error, process: 'end-accession', errorMessage: 'Object cannot be OCRd')] }

      it 'returns staging' do
        expect(presenter.status).to eq(:staging)
      end
    end

    context 'when the MID Item Deposit has deposit errors and the content is staging' do
      let(:deposit_errors) { ['The deposit stopped before it was complete'] }
      let(:content) { build(:content, staging_state: 'staging') }

      it 'returns deposit_stopped' do
        expect(presenter.status).to eq(:deposit_stopped)
        expect(presenter.status_group).to eq(:errors)
      end
    end

    context 'when the version is closed and not accessioning' do
      let(:closed) { true }

      it 'returns deposited' do
        expect(presenter.status).to eq(:deposited)
      end
    end

    context 'when the version is assembling' do
      let(:assembling) { true }

      it 'returns assembling' do
        expect(presenter.status).to eq(:assembling)
      end
    end

    context 'when the version is accessioning' do
      let(:closed) { true }
      let(:accessioning) { true }

      it 'returns depositing' do
        expect(presenter.status).to eq(:depositing)
      end
    end

    context 'when there are Processes in error' do
      let(:process_errors) { [build(:workflow_error, process: 'end-accession', errorMessage: 'Object cannot be OCRd')] }

      it 'returns error' do
        expect(presenter.status).to eq(:error)
      end
    end

    context 'when there are workflow errors while the version is still accessioning' do
      let(:closed) { true }
      let(:accessioning) { true }
      let(:process_errors) { [build(:workflow_error, process: 'end-accession', errorMessage: 'Object cannot be OCRd')] }

      it 'returns error' do
        expect(presenter.status).to eq(:error)
      end
    end
  end

  describe '#status_group' do
    context 'when the status is an error' do
      let(:process_errors) { [build(:workflow_error, process: 'shelve', errorMessage: 'Failed')] }

      it 'returns errors' do
        expect(presenter.status_group).to eq(:errors)
      end
    end

    context 'when the status is registered' do
      it 'returns not deposited' do
        expect(presenter.status_group).to eq(:not_deposited)
      end
    end

    context 'when the status is assembling' do
      let(:assembling) { true }

      it 'returns in progress' do
        expect(presenter.status_group).to eq(:in_progress)
      end
    end

    context 'when the status is deposited' do
      let(:closed) { true }

      it 'returns complete' do
        expect(presenter.status_group).to eq(:complete)
      end
    end
  end

  describe '#version_editable?' do
    context 'when the version is editable' do
      let(:editable) { true }

      it 'returns true' do
        expect(presenter.version_editable?).to be true
      end
    end

    context 'when the version is not editable' do
      it 'returns false' do
        expect(presenter.version_editable?).to be false
      end
    end
  end

  describe '#editable?' do
    context 'when the version is editable' do
      let(:editable) { true }

      it 'returns true' do
        expect(presenter.editable?).to be true
      end
    end

    context 'when the version is not editable but assembly stopped with a process in error' do
      let(:version_service) { version_service_double(closeable?: false, assembly_stopped_with_error?: true) }
      let(:process_errors) do
        [build(:workflow_error, workflowName: 'assemblyWF', process: 'jp2-create', errorMessage: 'Invalid image')]
      end

      it 'returns true' do
        expect(presenter.editable?).to be true
      end
    end

    context 'when the version is not editable' do
      it 'returns false' do
        expect(presenter.editable?).to be false
      end
    end
  end

  describe '#assembly_stopped_with_error?' do
    let(:version_service) { version_service_double(closeable?: false, assembly_stopped_with_error?: true) }

    context 'when there are workflow errors and assembly stopped' do
      let(:process_errors) do
        [build(:workflow_error, workflowName: 'assemblyWF', process: 'jp2-create', errorMessage: 'Invalid image')]
      end

      it 'returns true' do
        expect(presenter.assembly_stopped_with_error?).to be true
      end
    end

    context 'when there are no Processes in error' do
      it 'returns false without checking the version' do
        expect(presenter.assembly_stopped_with_error?).to be false
        expect(version_service).not_to have_received(:assembly_stopped_with_error?)
      end
    end
  end

  describe '#workflow_error_messages' do
    let(:process_errors) { [build(:workflow_error, process: 'end-accession', errorMessage: 'Object cannot be OCRd')] }

    it 'formats the Processes in error' do
      expect(presenter.workflow_error_messages).to eq(['end-accession : Object cannot be OCRd'])
    end
  end
end
