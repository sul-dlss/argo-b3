# frozen_string_literal: true

# Search-only Solr fields used by the Solr doc factories, so not in Search::Fields.
# Defined here rather than in spec/factories, which factory_bot_rails reloads on every
# code reload in development (redefining constants there warns).
module SolrTestFields
  ACCESS_TEXT_UNSTEMMED = 'access_text_unstemmed_im'
  ACCESS_TEXT = 'access_tenim'
  DESCRIPTIVE_TEXT = 'descriptive_tiv'
  FULL_TITLE_UNSTEMMED = 'full_title_unstemmed_im'
  FULL_TITLE = 'full_title_tenim'
end
