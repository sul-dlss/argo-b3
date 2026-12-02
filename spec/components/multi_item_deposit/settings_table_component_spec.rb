# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MultiItemDeposit::SettingsTableComponent, type: :component do
  let(:component) { described_class.new(multi_item_deposit_action:, item_deposit_actions:) }
  let(:user) { create(:user, email_address: 'jdoe@stanford.edu') }
  let(:multi_item_deposit_action) do
    create(:multi_item_deposit_action, user:, step: 'submitted', **attributes,
                                       created_at: Time.zone.parse('2026-06-11T20:00:00Z'),
                                       initiating_deposit_completed_at: Time.zone.parse('2026-06-11T21:00:00Z'),
                                       updated_at: Time.zone.parse('2026-06-12T04:19:31Z'))
  end
  let(:attributes) do
    { file_location: 'mount', mount_path: '/dor/staging/maps', publish_preserve_all: false, perform_ocr: false,
      perform_speech_to_text: false, version_description: 'Initial version', size: 58_000_000, file_count: 1200 }
  end
  let(:item_deposit_actions) do
    [build(:item_deposit_action, content_type: 'book'), build(:item_deposit_action, content_type: 'image'),
     build(:item_deposit_action, content_type: 'book'), build(:item_deposit_action, content_type: 'media')]
  end

  def rows
    page.all('table#settings-table tbody tr').to_h { |row| [row.find('th').text.strip, row.find('td').text.strip] }
  end

  it 'renders the Settings heading and every setting' do
    render_inline(component)

    expect(page).to have_css('table#settings-table caption h2', text: 'Settings')
    expect(rows).to eq(
      'Content types' => 'Book, image, media',
      'File location' => '/dor/staging/maps',
      'Structural metadata CSV' => 'No',
      'Publish/preserve settings' => 'Default by file type',
      'OCR' => 'No',
      'Captions/transcripts' => 'No',
      'Version description' => 'Initial version',
      'Number of items' => '4',
      'Total file count' => '1,200',
      'Total size' => '55.3 MB',
      'Started by' => 'jdoe',
      'Started at' => '2026-06-11 13:00:00 PT',
      'Submitted at' => '2026-06-11 14:00:00 PT',
      'Updated at' => '2026-06-11 21:19:31 PT'
    )
  end

  context 'when the files are on Globus, with OCR and speech to text, and all files published and preserved' do
    let(:attributes) do
      { file_location: 'globus', globus_path: 'jdoe/multi-item-deposit-12', publish_preserve_all: true,
        perform_ocr: true, ocr_languages: %w[English ArmenianEastern], perform_speech_to_text: true }
    end

    it 'renders Globus and its folder, the OCR languages, and the other settings' do
      render_inline(component)

      expect(rows).to include('File location' => 'Globus: jdoe/multi-item-deposit-12',
                              'Publish/preserve settings' => 'Publish and preserve all files',
                              'OCR' => 'English, Armenian (Eastern)',
                              'Captions/transcripts' => 'Yes')
    end
  end

  context 'when a structural metadata CSV was uploaded' do
    let(:attributes) do
      { structural_metadata_csv_source: 'upload', structural_metadata_csv_filename: 'my_structure.csv',
        publish_preserve_all: true }
    end

    it 'renders its filename and publish/preserve settings as not applicable' do
      render_inline(component)

      expect(rows).to include('Structural metadata CSV' => 'Uploaded: my_structure.csv',
                              'Publish/preserve settings' => 'Not applicable')
    end
  end

  context 'when the structural metadata CSV was from the file location' do
    let(:attributes) { { structural_metadata_csv_source: 'mount' } }

    it 'renders it as from the file location' do
      render_inline(component)

      expect(rows).to include('Structural metadata CSV' => 'From file location',
                              'Publish/preserve settings' => 'Not applicable')
    end
  end

  context 'when no Item Deposit can be OCRed or have speech to text' do
    let(:item_deposit_actions) { [build(:item_deposit_action, content_type: 'map')] }

    it 'renders OCR and captions/transcripts as not applicable' do
      render_inline(component)

      expect(rows).to include('Content types' => 'Map', 'OCR' => 'Not applicable',
                              'Captions/transcripts' => 'Not applicable')
    end
  end

  context 'when the file count was not recorded at Discovery' do
    let(:attributes) { { file_count: nil } }

    it 'renders it as not recorded' do
      render_inline(component)

      expect(rows).to include('Total file count' => 'Not recorded')
    end
  end
end
