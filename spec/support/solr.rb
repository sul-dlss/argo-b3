# frozen_string_literal: true

def reset_solr!
  solr = Search::SolrFactory.call
  solr.delete_by_query('*:*')
  solr.commit
end

# Resets solr before and after when configured with :solr
RSpec.configure do |config|
  config.around(:example, :solr) do |example|
    reset_solr!
    example.run
    reset_solr!
  end
end

# In a Claude Code cloud session, Solr starts on first use rather than with the session,
# so start this process's test Solr (see config/settings/test.yml). Many specs without
# the :solr tag also query Solr (e.g., pages with search counts), so every run needs it.
if ENV['CLAUDE_CODE_REMOTE'] == 'true'
  RSpec.configure do |config|
    config.before(:suite) do
      system(Rails.root.join('bin/cloud-services').to_s, "solr-test#{ENV['TEST_ENV_NUMBER'].presence || 1}",
             exception: true)
    end
  end
end
