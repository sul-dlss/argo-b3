# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Show::StatusComponent, type: :component do
  subject(:component) do
    described_class.new(object_status_presenter:, solr_doc:, deposit_form:, unsaved_content_changes:)
  end

  let(:deposit_form) { DepositDraftForm.new(version_description: 'Fixed the title') }

  let(:object_status_presenter) { ObjectStatusPresenter.new(druid:, process_errors:, version_service:, content:) }
  let(:solr_doc) { SolrDocPresenter.new(solr_doc: build(:solr_item, druid:, object_type:)) }
  let(:druid) { 'druid:bc123df4567' }
  let(:process_errors) { [] }
  let(:object_type) { 'item' }

  let(:version_service) do
    version_service_double(assembling?: assembling, accessioning?: accessioning, closed?: closed, editable?: editable,
                           version:)
  end
  let(:version) { 1 }
  let(:closed) { false }
  let(:editable) { false }
  let(:accessioning) { false }
  let(:assembling) { false }
  let(:content) { nil }
  let(:unsaved_content_changes) { false }

  context 'when the first version is open' do
    it 'renders the registered status' do
      render_inline(component)

      expect(page).to have_css('h2', text: 'Registered')
      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit item')
      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Add files and deposit')
      expect(page).to have_button('Deposit', class: %w[dropdown-toggle disabled], disabled: true)
    end
  end

  context 'when a later version is open' do
    let(:version) { 2 }

    it 'renders the draft status' do
      render_inline(component)

      expect(page).to have_css('h2', text: 'Deposited, in draft')
      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit item')
      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit files and structure')
      expect(page).to have_button('Deposit', class: %w[dropdown-toggle disabled], disabled: true)
    end
  end

  context 'when the item version is editable and the user can edit' do
    let(:closed) { true }
    let(:editable) { true }

    before do
      user = create(:user)
      create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
      allow(Current).to receive(:user).and_return(user)
    end

    it 'renders an enabled edit item link' do
      render_inline(component)

      expect(page).to have_link('Edit item', href: "/items/#{druid}/edit")
      expect(page).to have_no_css('a.disabled', text: 'Edit item')
    end

    it 'renders an enabled manage files link' do
      render_inline(component)

      expect(page).to have_link('Edit files and structure', href: "/contents/#{druid}/edit?open_on=structure")
      expect(page).to have_no_css('a.disabled', text: 'Edit files and structure')
    end
  end

  context 'when the item version is not editable' do
    before do
      user = create(:user)
      create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
      allow(Current).to receive(:user).and_return(user)
    end

    it 'renders a disabled edit item link' do
      render_inline(component)

      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit item')
      expect(page).to have_no_link('Edit item')
    end
  end

  context 'when the item version is editable but the user cannot edit' do
    let(:closed) { true }
    let(:editable) { true }

    before do
      allow(Current).to receive(:user).and_return(create(:user))
    end

    it 'renders a disabled edit item link' do
      render_inline(component)

      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit item')
      expect(page).to have_no_link('Edit item')
    end
  end

  context 'when the object is a collection whose version is editable and the user can edit' do
    let(:object_type) { 'collection' }
    let(:closed) { true }
    let(:editable) { true }

    before do
      user = create(:user)
      create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
      allow(Current).to receive(:user).and_return(user)
    end

    it 'renders the edit collection link' do
      render_inline(component)

      expect(page).to have_link('Edit collection', href: "/collections/#{druid}/edit")
    end
  end

  context 'when the object is an agreement' do
    let(:object_type) { 'agreement' }

    it 'renders disabled edit agreement and manage files links' do
      render_inline(component)

      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit agreement')
      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Add files and deposit')
    end
  end

  context 'when the agreement version is editable and the user can edit' do
    let(:object_type) { 'agreement' }
    let(:closed) { true }
    let(:editable) { true }

    before do
      user = create(:user)
      create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
      allow(Current).to receive(:user).and_return(user)
    end

    it 'renders enabled edit agreement and manage files links' do
      render_inline(component)

      expect(page).to have_link('Edit agreement', href: "/agreements/#{druid}/edit")
      expect(page).to have_no_css('a.disabled', text: 'Edit agreement')
      expect(page).to have_link('Edit files and structure', href: "/contents/#{druid}/edit?open_on=structure")
    end
  end

  context 'when the agreement version is editable but the user cannot edit' do
    let(:object_type) { 'agreement' }
    let(:closed) { true }
    let(:editable) { true }

    before do
      allow(Current).to receive(:user).and_return(create(:user))
    end

    it 'renders a disabled edit agreement link' do
      render_inline(component)

      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit agreement')
      expect(page).to have_no_link('Edit agreement')
    end
  end

  context 'when the object is a collection' do
    let(:object_type) { 'collection' }

    it 'renders the edit collection link without manage files' do
      render_inline(component)

      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit collection')
      expect(page).to have_no_css('a', text: 'Add files and deposit')
    end
  end

  context 'when the object is an APO' do
    let(:object_type) { 'APO' }

    it 'renders the edit APO link without manage files' do
      render_inline(component)

      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit APO')
      expect(page).to have_no_css('a', text: 'Add files and deposit')
    end
  end

  context 'when the APO version is editable and the user can edit' do
    let(:object_type) { 'APO' }
    let(:closed) { true }
    let(:editable) { true }

    before do
      user = create(:user)
      create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
      allow(Current).to receive(:user).and_return(user)
    end

    it 'renders an enabled edit APO link' do
      render_inline(component)

      expect(page).to have_link('Edit APO', href: "/apos/#{druid}/edit")
      expect(page).to have_no_css('a.disabled', text: 'Edit APO')
    end
  end

  context 'when the APO version is editable but the user cannot edit' do
    let(:object_type) { 'APO' }
    let(:closed) { true }
    let(:editable) { true }

    before do
      allow(Current).to receive(:user).and_return(create(:user))
    end

    it 'renders a disabled edit APO link' do
      render_inline(component)

      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit APO')
      expect(page).to have_no_link('Edit APO')
    end
  end

  context 'when the object is a virtual object' do
    let(:object_type) { 'virtual object' }

    it 'renders the item actions' do
      render_inline(component)

      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit item')
      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Add files and deposit')
      expect(page).to have_button('Deposit', class: %w[dropdown-toggle disabled], disabled: true)
    end

    context 'when the user can edit' do
      let(:editable) { true }

      before do
        user = create(:user)
        create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
        allow(Current).to receive(:user).and_return(user)
      end

      it 'links to editing the item and managing its files' do
        render_inline(component)

        expect(page).to have_link('Edit item', href: "/items/#{druid}/edit")
        expect(page).to have_link('Add files and deposit', href: "/contents/#{druid}/edit?open_on=structure")
        expect(page).to have_button('Deposit', class: 'dropdown-toggle', disabled: false)
      end
    end

    context 'when the files have unsaved changes' do
      let(:editable) { true }
      let(:unsaved_content_changes) { true }

      before do
        user = create(:user)
        create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
        allow(Current).to receive(:user).and_return(user)
      end

      it 'renders a disabled deposit button with a note' do
        render_inline(component)

        expect(page).to have_button('Deposit', class: %w[dropdown-toggle disabled], disabled: true)
        expect(page).to have_text('Files have unsaved changes.')
      end
    end
  end

  context 'when the item is a draft and the user can edit' do
    let(:editable) { true }

    before do
      user = create(:user)
      create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
      allow(Current).to receive(:user).and_return(user)
    end

    it 'renders an enabled deposit button' do
      render_inline(component)

      expect(page).to have_button('Deposit', class: 'dropdown-toggle', disabled: false)
      expect(page).to have_css("form[action='/objects/#{druid}/deposit'][method='post'] button[type='submit']",
                               text: 'Deposit')
      expect(page).to have_no_text('Files have unsaved changes.')
    end

    context 'when the files have unsaved changes' do
      let(:unsaved_content_changes) { true }

      it 'renders a disabled deposit button with a note' do
        render_inline(component)

        expect(page).to have_button('Deposit', class: %w[dropdown-toggle disabled], disabled: true)
        expect(page).to have_text('Files have unsaved changes. Deposit from "Add files and deposit".')
      end
    end
  end

  context 'when the collection is a draft and the user can edit' do
    let(:object_type) { 'collection' }
    let(:editable) { true }

    before do
      user = create(:user)
      create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
      allow(Current).to receive(:user).and_return(user)
    end

    it 'renders an enabled deposit button' do
      render_inline(component)

      expect(page).to have_css("form[action='/objects/#{druid}/deposit'] button", text: 'Deposit')
    end
  end

  context 'when the version is closed and not accessioning' do
    let(:closed) { true }

    it 'renders the deposited status' do
      render_inline(component)

      expect(page).to have_css('h2', text: 'Deposited')
      expect(page).to have_css('h2 i.bi-check-circle-fill')
      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit item')
      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit files and structure')
      expect(page).to have_no_button('Deposit')
    end
  end

  context 'when the version is accessioning' do
    let(:closed) { true }
    let(:accessioning) { true }

    it 'renders the depositing status' do
      render_inline(component)

      expect(page).to have_css('h2', text: 'Depositing...')
      expect(page).to have_text('Actions unavailable until deposit is complete.')
    end
  end

  context 'when the version is assembling' do
    let(:assembling) { true }

    it 'renders the assembling status' do
      render_inline(component)

      expect(page).to have_css('h2', text: 'Assembling...')
      expect(page).to have_text('Actions unavailable until deposit is complete.')
    end
  end

  context 'when there are workflow errors' do
    let(:process_errors) { [build(:workflow_error, process: 'end-accession', errorMessage: 'Object cannot be OCRd')] }

    it 'renders the error status with the parsed error message' do
      render_inline(component)

      expect(page).to have_css('h2', text: 'Error')
      expect(page).to have_css('h2 i.bi-exclamation-triangle-fill')
      expect(page).to have_text('end-accession : Object cannot be OCRd')
    end

    it 'renders no actions' do
      render_inline(component)

      expect(page).to have_no_css('a', text: 'Edit item')
      expect(page).to have_no_button('Deposit')
    end
  end

  context 'when assembly stopped with a process in error and the user can edit' do
    let(:process_errors) do
      [build(:workflow_error, workflowName: 'assemblyWF', process: 'jp2-create', errorMessage: 'Invalid image')]
    end
    let(:version_service) { version_service_double(closeable?: false, assembly_stopped_with_error?: true, version: 2) }

    before do
      user = create(:user)
      create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
      allow(Current).to receive(:user).and_return(user)
    end

    it 'renders the error with enabled edit and manage files links, without a deposit button' do
      render_inline(component)

      expect(page).to have_css('h2', text: 'Error')
      expect(page).to have_text('jp2-create : Invalid image')
      expect(page).to have_link('Edit item', href: "/items/#{druid}/edit")
      expect(page).to have_link('Edit files and structure', href: "/contents/#{druid}/edit?open_on=structure")
      expect(page).to have_no_button('Deposit')
    end

    context 'when the object is an agreement' do
      let(:object_type) { 'agreement' }

      it 'renders an enabled edit agreement link' do
        render_inline(component)

        expect(page).to have_link('Edit agreement', href: "/agreements/#{druid}/edit")
      end
    end
  end

  context 'when assembly stopped with a process in error but the user cannot edit' do
    let(:process_errors) do
      [build(:workflow_error, workflowName: 'assemblyWF', process: 'jp2-create', errorMessage: 'Invalid image')]
    end
    let(:version_service) { version_service_double(closeable?: false, assembly_stopped_with_error?: true, version: 2) }

    before do
      allow(Current).to receive(:user).and_return(create(:user))
    end

    it 'renders disabled edit and manage files links' do
      render_inline(component)

      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit item')
      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit files and structure')
    end
  end

  context 'when there are workflow errors while the version is still accessioning' do
    let(:closed) { true }
    let(:accessioning) { true }
    let(:process_errors) { [build(:workflow_error, process: 'end-accession', errorMessage: 'Object cannot be OCRd')] }

    it 'renders the error status' do
      render_inline(component)

      expect(page).to have_css('h2', text: 'Error')
    end
  end

  context 'when the content is staging' do
    let(:content) { build(:content, staging_state: 'staging') }

    it 'renders the staging status' do
      render_inline(component)

      expect(page).to have_css('h2', text: 'Staging files')
      expect(page).to have_text('Actions unavailable until deposit is complete.')
    end
  end

  context 'when the content failed staging' do
    let(:content) { build(:content, staging_state: 'staging_failed') }

    it 'renders the staging failed status with the support email' do
      render_inline(component)

      expect(page).to have_css('h2', text: 'Staging failed')
      expect(page).to have_css('h2 i.bi-exclamation-triangle-fill')
      expect(page).to have_text("Files could not be staged. Contact SDR support at #{Settings.support_email}")
      expect(page).to have_link(Settings.support_email, href: "mailto:#{Settings.support_email}")
      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Add files and deposit')
    end

    context 'when the item version is editable and the user can edit' do
      let(:editable) { true }

      before do
        user = create(:user)
        create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
        allow(Current).to receive(:user).and_return(user)
      end

      it 'renders an enabled manage files link' do
        render_inline(component)

        expect(page).to have_link('Add files and deposit', href: "/contents/#{druid}/edit?open_on=structure")
        expect(page).to have_no_css('a.disabled', text: 'Add files and deposit')
      end
    end
  end
end
