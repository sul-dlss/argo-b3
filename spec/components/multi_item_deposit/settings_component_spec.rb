# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MultiItemDeposit::SettingsComponent, type: :component do
  let(:component) { described_class.new(multi_item_deposit_action:, file_count: 1234) }
  let(:user) { create(:user, email_address: 'jdoe@stanford.edu') }
  let(:multi_item_deposit_action) do
    create(:multi_item_deposit_action, user:, mount_path: '/dor/staging/my-deposit', size: 2_000_000_000,
                                       version_description: 'Adding files',
                                       created_at: Time.zone.parse('2026-06-12 04:19:31 UTC'),
                                       initiating_deposit_completed_at: Time.zone.parse('2026-06-12 06:01:01 UTC'),
                                       updated_at: Time.zone.parse('2026-06-12 06:05:01 UTC'),
                                       **attributes)
  end
  let(:attributes) { {} }
  let(:content_types) { %w[book image book] }

  before do
    content_types.each do |content_type|
      create(:item_deposit_action, multi_item_deposit_action:, content_type:)
    end
  end

  def rows(table_label)
    page.all("table[aria-label='#{table_label}'] tr").to_h do |row|
      [row.find('th').text.strip, row.find('td').text.strip]
    end
  end

  it 'renders the deposit options and the counts and dates' do
    render_inline(component)

    expect(rows('Deposit options')).to eq(
      'Content types' => 'Book, image',
      'File location' => '/dor/staging/my-deposit',
      'Structural metadata CSV' => 'No',
      'Publish/preserve settings' => 'Default by file type',
      'OCR' => 'No',
      'Captions/transcripts' => 'Not applicable',
      'Version description' => 'Adding files'
    )
    expect(rows('Items, files, and dates')).to eq(
      'Number of items' => '3',
      'Total file count' => '1,234',
      'Total size' => '1.86 GB',
      'Started by' => 'jdoe',
      'Started at' => '2026-06-11 21:19:31 PT',
      'Submitted at' => '2026-06-11 23:01:01 PT',
      'Updated at' => '2026-06-11 23:05:01 PT'
    )
  end

  context 'when the files are on Globus, all files are published and preserved, and OCR is performed' do
    let(:attributes) do
      { file_location: 'globus', globus_path: 'jdoe/new', publish_preserve_all: true, perform_ocr: true,
        ocr_languages: %w[English ArmenianEastern] }
    end

    it 'renders the Globus folder, the publish and preserve setting, and the OCR languages' do
      render_inline(component)

      expect(rows('Deposit options')).to include('File location' => 'Globus: jdoe/new',
                                                 'Publish/preserve settings' => 'Publish and preserve all files',
                                                 'OCR' => 'English, Armenian (Eastern)')
    end
  end

  context 'when the structural metadata CSV was uploaded' do
    let(:attributes) do
      { structural_metadata_csv_source: 'upload', structural_metadata_csv_filename: 'structure.csv' }
    end

    it 'renders the filename and that publish and preserve settings are not applicable' do
      render_inline(component)

      expect(rows('Deposit options')).to include('Structural metadata CSV' => 'Uploaded: structure.csv',
                                                 'Publish/preserve settings' => 'Not applicable')
    end
  end

  context 'when the structural metadata CSV is from the file location' do
    let(:attributes) { { structural_metadata_csv_source: 'mount' } }

    it 'renders that it is from the file location' do
      render_inline(component)

      expect(rows('Deposit options')).to include('Structural metadata CSV' => 'From file location')
    end
  end

  context 'when no item can be OCRed' do
    let(:content_types) { %w[object] }

    it 'renders that OCR is not applicable' do
      render_inline(component)

      expect(rows('Deposit options')).to include('Content types' => 'File', 'OCR' => 'Not applicable')
    end
  end

  context 'when an item is media' do
    let(:content_types) { %w[media] }

    before { allow(Settings.feature_flags).to receive(:speech_to_text_workflow).and_return(true) }

    context 'when captions and transcripts are made' do
      let(:attributes) { { perform_speech_to_text: true } }

      it 'renders yes' do
        render_inline(component)

        expect(rows('Deposit options')).to include('Captions/transcripts' => 'Yes')
      end
    end

    context 'when captions and transcripts are not made' do
      it 'renders no' do
        render_inline(component)

        expect(rows('Deposit options')).to include('Captions/transcripts' => 'No')
      end
    end
  end
end
