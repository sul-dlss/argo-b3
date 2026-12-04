# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ItemsRegistrationFormSerializer do
  let(:form) do
    ItemsRegistrationForm.new(items_choice: ItemsRegistrationForm::UPLOAD_CSV_CHOICE, csv_file:)
  end

  let(:csv_file) { fixture_file_upload('register_multiple_items.csv', 'text/csv') }

  let(:expected_csv) do
    "barcode,folio_instance_hrid,source_id,title\n" \
      "36105212345678,in11403803,sul:first-item,First title\n" \
      "36105287654321,in11403804,sul:second-item,Second title\n"
  end

  it 'serializes the uploaded csv file as a normalized csv string' do
    serialized = described_class.serialize(form)

    expect(serialized[:attributes]).not_to have_key('csv_file')
    expect(serialized[:attributes]['csv']).to eq(expected_csv)
  end

  it 'serializes and deserializes an ItemsRegistrationForm' do
    serialized = described_class.serialize(form)
    # Change to JSON and back to simulate ActiveJob serialization.
    serialized = JSON.parse(serialized.to_json)
    deserialized = described_class.deserialize(serialized)

    expect(deserialized).to be_a(ItemsRegistrationForm)
    expect(deserialized.csv).to eq(expected_csv)
    expect(deserialized.csv_file).to be_nil
  end

  context 'with an embargo release date' do
    let(:form) { ItemsRegistrationForm.new(with_embargo: true, embargo_release_date:) }

    def round_trip(form)
      described_class.deserialize(JSON.parse(described_class.serialize(form).to_json))
    end

    context 'when typed as YYYY-MM-DD' do
      let(:embargo_release_date) { '2027-03-01' }

      it 'deserializes the date as typed, which is valid' do
        deserialized = round_trip(form)

        expect(deserialized.embargo_release_date_typed).to eq('2027-03-01')
        expect(deserialized.embargo_release_date).to eq(Time.find_zone(Constants::TIME_ZONE).parse('2027-03-01'))
        deserialized.valid?
        expect(deserialized.errors[:embargo_release_date]).to be_empty
      end
    end

    context 'when typed in another format' do
      let(:embargo_release_date) { '2027/03/01' }

      it 'deserializes the date as typed, which is invalid' do
        deserialized = round_trip(form)

        deserialized.valid?
        expect(deserialized.errors[:embargo_release_date]).to eq(['must be a date in YYYY-MM-DD format'])
      end
    end

    context 'when not typed (e.g., copied from an item)' do
      let(:embargo_release_date) { Time.zone.parse('2027-03-01T08:00:00Z') }

      it 'deserializes the date' do
        deserialized = round_trip(form)

        expect(deserialized.embargo_release_date).to eq(Time.zone.parse('2027-03-01T08:00:00Z'))
        deserialized.valid?
        expect(deserialized.errors[:embargo_release_date]).to be_empty
      end
    end
  end

  context 'when the form has an Excel file' do
    let(:csv_file) { fixture_file_upload('catalog_record_id_and_barcode.xlsx') }

    it 'normalizes the uploaded file to a csv string' do
      serialized = described_class.serialize(form)

      expect(serialized[:attributes]['csv']).to start_with('Druid,Catkey,Barcode')
    end
  end

  context 'when the uploaded file cannot be read' do
    let(:csv_file) { fixture_file_upload('catalog_record_id_and_barcode.xls') }

    it 'serializes the error message in csv_error' do
      serialized = described_class.serialize(form)

      expect(serialized[:attributes]['csv']).to be_nil
      expect(serialized[:attributes]['csv_error']).to eq('Unsupported upload file type')
    end
  end

  context 'when the form has already been serialized' do
    let(:form) do
      ItemsRegistrationForm.new(items_choice: ItemsRegistrationForm::UPLOAD_CSV_CHOICE, csv: expected_csv)
    end

    it 'retains the csv' do
      serialized = described_class.serialize(form)

      expect(serialized[:attributes]['csv']).to eq(expected_csv)
    end
  end

  context 'when not an ItemsRegistrationForm' do
    it 'does not serialize the object' do
      expect(described_class.serialize?(ResultsSearchForm.new)).to be(false)
    end
  end
end
