# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Show::EditObjectPencilComponent, type: :component do
  subject(:component) { described_class.new(object_status_presenter:, solr_doc:, label: 'Edit agreement') }

  let(:object_status_presenter) do
    ObjectStatusPresenter.new(druid:, process_errors: [], version_service:, content: nil)
  end
  let(:solr_doc) { SolrDocPresenter.new(solr_doc: build(:solr_admin_policy, druid:)) }
  let(:druid) { 'druid:bc123df4567' }
  let(:version_service) do
    version_service_double(assembling?: false, accessioning?: false, closed?: false, editable?: editable, version: 2)
  end
  let(:editable) { true }
  let(:user) { create(:user) }

  before { allow(Current).to receive(:user).and_return(user) }

  context 'when the APO is editable and the user may edit it' do
    before { create(:permission, :edit, workgroup: user.groups.first, target_druid: druid) }

    it 'renders an enabled pencil linking to the Edit APO page' do
      render_inline(component)

      expect(page).to have_link('Edit agreement', href: "/apos/#{druid}/edit")
      expect(page).to have_no_css('a.disabled')
    end

    context 'when the APO is not editable' do
      let(:editable) { false }

      it 'renders a disabled pencil' do
        render_inline(component)

        expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit agreement')
        expect(page).to have_no_link('Edit agreement')
      end
    end
  end

  context 'when the user may not edit the APO' do
    it 'renders a disabled pencil' do
      render_inline(component)

      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit agreement')
      expect(page).to have_no_link('Edit agreement')
    end
  end

  context 'when the object is an agreement the user may edit' do
    subject(:component) { described_class.new(object_status_presenter:, solr_doc:, label: 'Edit source ID') }

    let(:solr_doc) { SolrDocPresenter.new(solr_doc: build(:solr_item, :agreement, druid:)) }

    before { create(:permission, :edit, workgroup: user.groups.first, target_druid: druid) }

    it 'renders an enabled pencil linking to the Edit agreement page' do
      render_inline(component)

      expect(page).to have_link('Edit source ID', href: "/agreements/#{druid}/edit")
    end
  end

  context 'when the object is a collection the user may edit' do
    subject(:component) do
      described_class.new(object_status_presenter:, solr_doc:, label: 'Edit APO and rights', tab: :rights)
    end

    let(:solr_doc) { SolrDocPresenter.new(solr_doc: build(:solr_collection, druid:)) }

    before { create(:permission, :edit, workgroup: user.groups.first, target_druid: druid) }

    it 'renders an enabled pencil linking to the edit collection form on the tab' do
      render_inline(component)

      expect(page).to have_link('Edit APO and rights', href: "/collections/#{druid}/edit?tab=rights")
    end
  end
end
