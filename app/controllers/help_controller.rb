# frozen_string_literal: true

# The staff help guide: public pages, as HTML for people and as Markdown (and llms.txt) for agents.
class HelpController < ApplicationController
  allow_unauthenticated_access
  # Public pages with no record to authorize.
  skip_verify_authorized
  layout 'help'

  def index
    @page = HelpPage.find(HelpPage::INDEX_ID)
    @pages_by_section = HelpPage.by_section
    respond_to do |format|
      format.html
      format.md { render content_type: 'text/markdown' }
    end
  end

  def show
    @page = HelpPage.find(params.expect(:id))
    respond_to do |format|
      format.html
      format.md { render plain: @page.markdown, content_type: 'text/markdown' }
    end
  end

  def llms
    @page = HelpPage.find(HelpPage::INDEX_ID)
    @pages_by_section = HelpPage.by_section
    render formats: :text, content_type: 'text/plain'
  end
end
