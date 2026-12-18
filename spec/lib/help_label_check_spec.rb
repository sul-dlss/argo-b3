# frozen_string_literal: true

require 'rails_helper'

RSpec.describe HelpLabelCheck do
  subject(:check) { described_class.new(help_paths:, source_paths: [source_path]) }

  let(:help_paths) { Rails.root.glob('spec/fixtures/help/*.md') }
  let(:source_path) { Rails.root.join('tmp/help_label_check_source.html.erb') }

  before { File.write(source_path, %(<%= button_tag 'Search' %>\n<%= link_to 'Go &amp; see', '/' %>)) }

  after { FileUtils.rm_f(source_path) }

  it 'reports labels that are not in the source, with their location' do
    expect(check.offenses.map(&:to_s))
      .to eq(['spec/fixtures/help/register-an-item.md:8:7: label not found in the app: No such button'])
  end
end
