# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Show::FileSetComponent, type: :component do
  let(:component) { described_class.new(content_file_set:, content_file_set_counter: 1, content_file_set_total: 2) }

  let(:content_file_set) do
    instance_double(ContentFileSet, file_set_type: 'file', label: 'Resource 2', content_files: [content_file])
  end

  let(:content_file) do
    instance_double(ContentFile,
                    filepath: 'image1.tif',
                    size: 1024,
                    mime_type: 'image/tiff',
                    view: 'world',
                    download: 'stanford',
                    location: 'spec',
                    publish: true,
                    preserve: true,
                    use: 'transcription',
                    language_tag: 'en')
  end

  it 'renders the resource heading and label' do
    render_inline(component)

    expect(page).to have_css('.card.file-set-card > .card-body > .card-title h4.h3', exact_text: 'Resource (2):')
    expect(page).to have_css('.card-title', text: 'Resource (2): file')
    expect(page).to have_css('.card-title', text: 'Label: Resource 2')
  end

  context 'with a heading level' do
    let(:component) do
      described_class.new(content_file_set:, content_file_set_counter: 1, content_file_set_total: 2, heading_level: :h3)
    end

    it 'renders the resource heading at that level' do
      render_inline(component)

      expect(page).to have_css('.card.file-set-card > .card-body > .card-title h3.h3', exact_text: 'Resource (2):')
      expect(page).to have_no_css('h4')
    end
  end

  it 'renders a row for each content file' do
    render_inline(component)

    expect(page).to have_css("table[aria-label='Files for resource 2']")
    expect(page).to have_css('th', text: 'File name')
    expect(page).to have_css('td', text: 'image1.tif')
    expect(page).to have_css('td', text: 'Size: 1 KB; Type: image/tiff')
    expect(page).to have_css('td', text: 'World')
    expect(page).to have_css('td', text: 'Stanford')
    expect(page).to have_css('td', text: 'Special collections')
    expect(page).to have_css('td', text: 'Transcription')
    expect(page).to have_css('td', text: 'en')
  end

  it 'shows checkmarks for publish and preserve' do
    render_inline(component)

    expect(page).to have_css('td', text: '✔', count: 2)
  end

  it 'does not render a shelve column' do
    render_inline(component)

    expect(page).to have_no_css('th', text: 'Shelve')
  end

  context 'when shelve is separate from publish' do
    let(:component) do
      described_class.new(content_file_set:, content_file_set_counter: 1, content_file_set_total: 2,
                          separate_shelve: true)
    end
    let(:content_file) do
      instance_double(ContentFile, filepath: 'archive.warc', size: 1024, mime_type: 'application/warc',
                                   view: 'world', download: 'world', location: nil, publish: false,
                                   shelve: true, preserve: true, use: nil, language_tag: nil)
    end

    it 'renders a shelve column between publish and preserve' do
      render_inline(component)

      expect(page.all('thead th').map { |header| header.text.strip })
        .to eq(['File name', 'View', 'Download', 'Location', 'Publish', 'Shelve', 'Preserve', 'Role', 'Language'])
      expect(page.all('tbody td').map { |cell| cell.text.strip }[4..6]).to eq(['', '✔', '✔'])
    end
  end

  context 'when the content file has no location' do
    let(:content_file) do
      instance_double(ContentFile,
                      filepath: 'image1.tif',
                      size: 1024,
                      mime_type: 'image/tiff',
                      view: 'world',
                      download: 'stanford',
                      location: nil,
                      publish: false,
                      preserve: false,
                      use: nil,
                      language_tag: nil)
    end

    it 'renders an empty location cell and no checkmarks' do
      render_inline(component)

      expect(page).to have_css('td', text: 'No role')
      expect(page).to have_css('td', text: '✔', count: 0)
    end
  end

  context 'when the label is blank' do
    let(:content_file_set) do
      instance_double(ContentFileSet, file_set_type: 'file', label: '', content_files: [content_file])
    end

    it 'does not render a label' do
      render_inline(component)

      expect(page).to have_no_css('.card-title', text: 'Label:')
    end
  end

  it 'does not render download links' do
    render_inline(component)

    expect(page).to have_no_link('Download image1.tif')
  end

  context 'when a file download presenter is provided' do
    let(:component) do
      described_class.new(content_file_set:, content_file_set_counter: 1, content_file_set_total: 2,
                          file_download_presenter:)
    end
    let(:file_download_presenter) { instance_double(FileDownloadPresenter, link: '/download/image1.tif') }

    it 'renders a download link that is not handled by Turbo' do
      render_inline(component)

      expect(page).to have_css('a[href="/download/image1.tif"][data-turbo="false"]', text: 'Download image1.tif')
      expect(file_download_presenter).to have_received(:link).with(content_file:)
    end

    context 'when the file is not available for download' do
      let(:file_download_presenter) { instance_double(FileDownloadPresenter, link: nil) }

      it 'does not render a download link' do
        render_inline(component)

        expect(page).to have_no_link('Download image1.tif')
      end
    end
  end

  it 'does not render edit or delete buttons' do
    render_inline(component)

    expect(page).to have_no_link('Edit resource 2')
    expect(page).to have_no_button('Delete resource 2')
    expect(page).to have_no_button('Move resource 2 up')
    expect(page).to have_no_button('Move resource 2 down')
    expect(page).to have_no_css('[data-disable-actions-target]')
  end

  context 'when a content token is provided' do
    let(:component) do
      described_class.new(content_file_set:, content_file_set_counter: 1, content_file_set_total: 2,
                          content_token: 'abc123')
    end
    let(:content_file_set) { create(:content_file_set) }

    it 'renders a delete button that confirms and submits from the page' do
      render_inline(component)

      expect(page).to have_css("form[action='/contents/abc123/content_file_sets/#{content_file_set.id}']" \
                               "[data-turbo-confirm='Delete resource 2 and its files?']")
      expect(page).to have_css('input[name="_method"][value="delete"]', visible: :hidden)
      expect(page).to have_button('Delete resource 2')
      expect(page).to have_css('form[data-turbo-frame="_top"]')
    end

    it 'renders disableable edit, move, and delete buttons' do
      render_inline(component)

      expect(page).to have_css('a[data-disable-actions-target="disableable"]', text: 'Edit resource 2')
      fieldset = page.find('.card-title fieldset[data-disable-actions-target="disableable"]')
      expect(fieldset).to have_button('Move resource 2 up')
      expect(fieldset).to have_button('Delete resource 2')
    end

    it 'renders move buttons between the label and the delete button' do
      render_inline(described_class.new(content_file_set:, content_file_set_counter: 1, content_token: 'abc123',
                                        content_file_set_total: 3))

      expect(page).to have_css("form[action='/contents/abc123/content_file_sets/#{content_file_set.id}/move" \
                               "?direction=up']")
      expect(page).to have_css('input[name="_method"][value="patch"]', visible: :hidden, count: 2)
      buttons = page.all('.card-title button').map { |button| button.text.strip }
      expect(buttons).to eq(['Move resource 2 up', 'Move resource 2 down', 'Delete resource 2'])
    end

    it 'does not render a move up button for the first resource' do
      render_inline(described_class.new(content_file_set:, content_file_set_counter: 0, content_token: 'abc123',
                                        content_file_set_total: 3))

      expect(page).to have_no_button('Move resource 1 up')
      expect(page).to have_button('Move resource 1 down')
    end

    it 'does not render a move down button for the last resource' do
      render_inline(described_class.new(content_file_set:, content_file_set_counter: 2, content_token: 'abc123',
                                        content_file_set_total: 3))

      expect(page).to have_button('Move resource 3 up')
      expect(page).to have_no_button('Move resource 3 down')
    end

    it 'does not render move buttons for the only resource' do
      render_inline(described_class.new(content_file_set:, content_file_set_counter: 0, content_token: 'abc123',
                                        content_file_set_total: 1))

      expect(page).to have_no_button('Move resource 1 up')
      expect(page).to have_no_button('Move resource 1 down')
    end
  end
end
