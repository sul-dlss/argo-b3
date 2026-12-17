# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Description field editor previews' do
  let(:druid) { 'druid:bc123df4567' }
  let(:cocina_object) { build(:dro_with_metadata, id: druid) }
  let(:user) { create(:user, :reader) }

  before do
    allow(Sdr::Repository).to receive(:find).with(druid:).and_return(cocina_object)
    sign_in(user)
  end

  describe 'field_json' do
    let(:params) do
      { field_type: 'contributor',
        item: { description_fields: { contributor: [{ name_value: 'Smith, Jane', type: 'person', primary: '1' }] } } }
    end

    context 'when the user can edit the object' do
      before { create(:permission, :edit, workgroup: user.groups.first, target_druid: druid) }

      it 'returns the cocina JSON for the entry' do
        post("/objects/#{druid}/description/field_json", params:)

        expect(response.parsed_body).to include('name' => [hash_including('value' => 'Smith, Jane')],
                                                'type' => 'person', 'status' => 'primary')
      end

      context 'with an entry edited as invalid JSON' do
        let(:params) do
          { field_type: 'title', item: { description_fields: { title: [{ _raw_json: '{"value": ' }] } } }
        end

        it 'responds that the entry cannot be processed' do
          post("/objects/#{druid}/description/field_json", params:)

          expect(response).to have_http_status(:unprocessable_content)
        end
      end
    end

    context 'when the user cannot edit the object' do
      it 'denies access' do
        post("/objects/#{druid}/description/field_json", params:)

        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe 'render_field' do
    let(:params) { { field_type: 'note', json: { value: 'An abstract.', type: 'abstract' }.to_json } }

    context 'when the user can edit the object' do
      before { create(:permission, :edit, workgroup: user.groups.first, target_druid: druid) }

      it 'renders the fields for the entry' do
        post("/objects/#{druid}/description/render_field", params:)

        page = Capybara.string(response.body)
        expect(page).to have_css('textarea[name^="item[description_fields][note]"][name$="[value]"]',
                                 text: 'An abstract.')
      end
    end

    context 'when the user cannot edit the object' do
      it 'denies access' do
        post("/objects/#{druid}/description/render_field", params:)

        expect(response).to redirect_to(root_path)
      end
    end
  end
end
