# frozen_string_literal: true

# Checks that each label the help guide quotes in backticks (the exact text of a button, link, or field)
# still appears in the app's views, components, Ruby, or locale files, so renamed and removed labels are caught.
class HelpLabelCheck
  LABEL = /`([^`\n]+)`/
  Offense = Struct.new(:path, :line, :column, :label) do
    def to_s
      "#{path}:#{line}:#{column}: label not found in the app: #{label}"
    end
  end

  # @param help_paths [Array<Pathname>] the help pages to check
  # @param source_paths [Array<Pathname>] the files whose text the labels must appear in
  def initialize(help_paths:, source_paths:)
    @help_paths = help_paths
    @source_paths = source_paths
  end

  def self.default
    root = Rails.root
    gem_root = Pathname(Gem::Specification.find_by_name('sdr_view_components').gem_dir)
    new(help_paths: root.glob('docs/help/*.md'),
        source_paths: root.glob('{app,lib}/**/*.{erb,rb}') + root.glob('config/**/*.yml') +
                      gem_root.glob('app/**/*.{erb,rb}'))
  end

  # @return [Array<Offense>]
  def offenses
    help_paths.flat_map do |path|
      File.readlines(path).each_with_index.flat_map do |text, index|
        line_offenses(path.relative_path_from(Rails.root), text, index + 1)
      end
    end
  end

  private

  def line_offenses(path, text, line)
    text.to_enum(:scan, LABEL).filter_map do
      match = Regexp.last_match
      Offense.new(path, line, match.begin(0) + 1, match[1]) unless found?(match[1])
    end
  end

  attr_reader :help_paths, :source_paths

  def found?(label)
    [label, ERB::Util.h(label), label.gsub('"', '\"')].any? { |variant| source_text.include?(variant) }
  end

  def source_text
    @source_text ||= source_paths.map { |path| File.read(path) }.join("\n")
  end
end
