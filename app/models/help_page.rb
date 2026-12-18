# frozen_string_literal: true

# A page of the public staff help guide: a Markdown file in docs/help with YAML front matter (title, summary,
# section, position). See README "Help guide" for how pages are written.
class HelpPage
  DIRECTORY = Rails.root.join('docs/help')
  INDEX_ID = 'index'
  # Sections in the order the help index lists them.
  SECTIONS = ['Getting started', 'Find objects', 'Register', 'Deposit', 'Change a deposited item',
              'Organize and administer', 'Retrieve files', 'Reports'].freeze
  FRONT_MATTER = /\A---\n(.*?)\n---\n/m

  # Renders relative links to other pages (e.g., `redeposit.md`) as links to their HTML pages.
  class Renderer < Redcarpet::Render::HTML
    def link(link, title, content)
      href = link.match?(/\A[\w-]+\.md(#[\w-]+)?\z/) ? link.sub('.md', '') : link
      title_attribute = title.present? ? %( title="#{ERB::Util.h(title)}") : ''
      %(<a href="#{ERB::Util.h(href)}"#{title_attribute}>#{content}</a>)
    end
  end

  # @return [Array<HelpPage>] the task pages, in index order
  def self.all
    DIRECTORY.glob('*.md')
             .map { |path| from_file(path) }
             .reject { |page| page.id == INDEX_ID }
             .sort_by { |page| [SECTIONS.index(page.section), page.position] }
  end

  # @return [HelpPage] the page with the id, or the index
  # @raise [ActiveRecord::RecordNotFound] if there is no such page
  def self.find(id)
    path = DIRECTORY.join("#{id}.md")
    raise ActiveRecord::RecordNotFound, "No help page #{id}" unless path.file?

    from_file(path)
  end

  # @return [Hash{String => Array<HelpPage>}] the task pages by section, in index order
  def self.by_section
    all.group_by(&:section)
  end

  def self.from_file(path)
    text = File.read(path)
    front_matter = YAML.safe_load(text[FRONT_MATTER, 1])
    new(id: File.basename(path, '.md'), body: text.sub(FRONT_MATTER, '').strip, front_matter:)
  end
  private_class_method :from_file

  # @param front_matter [Hash] title and summary, and for task pages section and position
  def initialize(id:, body:, front_matter:)
    @id = id
    @body = body
    @title = front_matter.fetch('title')
    @summary = front_matter.fetch('summary')
    @section = front_matter['section']
    @position = front_matter.fetch('position', 0)
  end

  attr_reader :id, :title, :summary, :body, :section, :position

  # @return [String] the page as Markdown, titled, as agents read it
  def markdown
    "# #{title}\n\n#{summary}\n\n#{body}\n"
  end

  # @return [String] the body as HTML (the page's own trusted content)
  def body_html
    Redcarpet::Markdown.new(Renderer.new(with_toc_data: true), tables: true, no_intra_emphasis: true)
                       .render(body)
  end
end
