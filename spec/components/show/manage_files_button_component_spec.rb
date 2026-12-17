# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Show::ManageFilesButtonComponent, type: :component do
  subject(:component) { described_class.new(object_status_presenter:, solr_doc:) }

  let(:object_status_presenter) do
    ObjectStatusPresenter.new(druid:, process_errors: [], version_service:, content: nil)
  end
  let(:solr_doc) { SolrDocPresenter.new(solr_doc: build(:solr_item, druid:, object_type:)) }
  let(:druid) { 'druid:bc123df4567' }
  let(:object_type) { 'item' }
  let(:version_service) do
    version_service_double(assembling?: false, accessioning?: false, closed?: false, editable?: editable, version: 2)
  end
  let(:editable) { true }
  let(:user) { create(:user) }

  before do
    allow(Current).to receive(:user).and_return(user)
  end

  context 'when the object is editable and the user may edit it' do
    before do
      create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
    end

    it 'renders a link to managing files that opens on add and edit files' do
      render_inline(component)

      expect(page).to have_link('Edit files and structure', href: "/contents/#{druid}/edit?open_on=files")
      expect(page).to have_no_css('a.disabled', text: 'Edit files and structure')
    end

    context 'when rendering the pencil variant' do
      subject(:component) { described_class.new(object_status_presenter:, solr_doc:, variant: :pencil) }

      it 'renders a link to managing files that opens on item details' do
        render_inline(component)

        expect(page).to have_link('Edit content type', href: "/contents/#{druid}/edit?open_on=first")
        expect(page).to have_no_text('Edit files and structure')
      end
    end
  end

  context 'when the user may not edit the object' do
    it 'renders a disabled link' do
      render_inline(component)

      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit files and structure')
      expect(page).to have_no_link('Edit files and structure')
    end
  end

  context 'when the object is not editable' do
    let(:editable) { false }

    before do
      create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
    end

    it 'renders a disabled link' do
      render_inline(component)

      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit files and structure')
    end
  end

  context 'when the object has no content' do
    let(:object_type) { 'collection' }

    before do
      create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
    end

    it 'renders a disabled link' do
      render_inline(component)

      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit files and structure')
    end
  end
end
