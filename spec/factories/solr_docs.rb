# frozen_string_literal: true

FactoryBot.define do
  # Note that these factories are independent because they each
  # may have different fields.
  factory :solr_item, class: 'Hash', traits: [:with_projects] do
    transient do
      druid { generate(:unique_druid) }
      sequence(:title) { |n| "Test Item #{n}" }
      sort_title { title.downcase }
      object_type { 'item' }
      content_type { 'book' }
      apo_druid { generate(:unique_druid) }
      projects { [] }
      tags { [] }
      sequence(:tickets) { |n| ["TESTREQ-#{n}"] }
      workflows { [] }
      mimetypes { ['application/pdf', 'image/jpeg'] }
      released_to { [] }
      released_to_earthworks { true }
      released_to_purl_sitemap { true }
      released_to_searchworks { true }
      access_rights { %w[dark stanford] }
      earliest_accessioned_date { 1.year.ago }
      earliest_registered_date { nil }
      last_deposited_date { nil }
      last_updated_date { nil }
      last_updated_by { nil }
      collection_druids { [generate(:unique_druid)] }
      collection_titles { ['David Rumsey Map Collection'] }
      admin_policy_titles { ['University Archives'] }
      dates { ['2001'] }
      publication_year { Integer(dates.first, exception: false) }
      topics { ['Marching bands'] }
      regions { ['Palo Alto'] }
      genres { ['Maps'] }
      languages { ['English'] }
      author { 'John Doe' }
      publisher { ['Famous Publisher'] }
      publication_place { ['New York'] }
      first_shelved_image { nil }
      source_id { nil }
      identifiers { [] }
      dois { [] }
      barcodes { [] }
      status { nil }
      workflow_errors { [] }
      last_workflow_error_date { nil }
      access_text { [] }
      descriptive_text { nil }
    end

    initialize_with do
      {
        Search::Fields::ID => druid,
        Search::Fields::BARE_DRUID => DruidSupport.bare_druid_from(druid),
        Search::Fields::TITLE => title,
        Search::Fields::SORT_TITLE => sort_title,
        Search::Fields::AUTHOR => author,
        Search::Fields::OBJECT_TYPES => [object_type],
        Search::Fields::CONTENT_TYPES => [content_type],
        Search::Fields::APO_DRUID => [apo_druid],
        Search::Fields::PROJECTS => projects,
        Search::Fields::PROJECTS_EXPLODED => explode_hierarchy(values: projects),
        Search::Fields::PROJECTS_HIERARCHICAL => explode_hierarchy(values: projects, as_hierarchical: true),
        Search::Fields::ALL_TAGS => tags,
        Search::Fields::OTHER_TAGS_EXPLODED => explode_hierarchy(values: tags),
        Search::Fields::OTHER_HIERARCHICAL_TAGS => explode_hierarchy(values: tags, as_hierarchical: true),
        Search::Fields::TICKETS => tickets,
        Search::Fields::WPS_WORKFLOWS => explode_hierarchy(values: workflows, delimiter: ':'),
        Search::Fields::WPS_HIERARCHICAL_WORKFLOWS => explode_hierarchy(values: workflows, as_hierarchical: true,
                                                                        delimiter: ':'),
        Search::Fields::MIMETYPES => mimetypes,
        Search::Fields::RELEASED_TO => released_to,
        Search::Fields::RELEASED_TO_EARTHWORKS => released_to_earthworks ? Time.now.utc.iso8601 : nil,
        Search::Fields::RELEASED_TO_PURL_SITEMAP => released_to_purl_sitemap ? Time.now.utc.iso8601 : nil,
        Search::Fields::RELEASED_TO_SEARCHWORKS => released_to_searchworks ? Time.now.utc.iso8601 : nil,
        Search::Fields::ACCESS_RIGHTS => access_rights,
        Search::Fields::EARLIEST_ACCESSIONED_DATE => earliest_accessioned_date.utc.iso8601,
        Search::Fields::EARLIEST_REGISTERED_DATE => earliest_registered_date&.utc&.iso8601,
        Search::Fields::LAST_DEPOSITED_DATE => last_deposited_date&.utc&.iso8601,
        Search::Fields::LAST_UPDATED_DATE => last_updated_date&.utc&.iso8601,
        Search::Fields::LAST_UPDATED_BY => last_updated_by,
        Search::Fields::COLLECTION_DRUIDS => collection_druids,
        Search::Fields::COLLECTION_TITLES => collection_titles,
        Search::Fields::COLLECTION_TITLE_DRUIDS => collection_titles.zip(collection_druids).map do |title, druid|
          "#{title}:#{druid}"
        end,
        Search::Fields::APO_TITLE => admin_policy_titles,
        Search::Fields::APO_TITLE_DRUID => admin_policy_titles.map { |title| "#{title}:#{apo_druid}" },
        Search::Fields::PUBLISHER => publisher,
        Search::Fields::PUBLICATION_DATE => dates,
        Search::Fields::PUBLICATION_YEAR => publication_year,
        Search::Fields::PUBLICATION_PLACE => publication_place,
        Search::Fields::SOURCE_ID => source_id,
        Search::Fields::TOPICS => topics,
        Search::Fields::REGIONS => regions,
        Search::Fields::GENRES => genres,
        Search::Fields::LANGUAGES => languages,
        Search::Fields::PURL => "https://purl.stanford.edu/#{DruidSupport.bare_druid_from(druid)}",
        Search::Fields::FIRST_SHELVED_IMAGE => first_shelved_image,
        Search::Fields::IDENTIFIERS => identifiers,
        Search::Fields::DOI => dois,
        Search::Fields::BARCODES => barcodes,
        Search::Fields::STATUS => status,
        Search::Fields::WORKFLOW_ERRORS => workflow_errors,
        Search::Fields::LAST_WORKFLOW_ERROR_DATE => last_workflow_error_date&.utc&.iso8601,
        SolrTestFields::ACCESS_TEXT_UNSTEMMED => access_text,
        SolrTestFields::ACCESS_TEXT => access_text,
        SolrTestFields::DESCRIPTIVE_TEXT => descriptive_text,
        SolrTestFields::FULL_TITLE_UNSTEMMED => title,
        SolrTestFields::FULL_TITLE => title
      }
    end

    to_create do |solr_doc|
      Search::SolrFactory.call.add(solr_doc)
      Search::SolrFactory.call.commit
    end

    trait :agreement do
      transient do
        object_type { 'agreement' }
      end
    end
  end

  factory :solr_collection, class: 'Hash', traits: [:with_projects] do
    transient do
      druid { generate(:unique_druid) }
      sequence(:title) { |n| "Test Collection #{n}" }
      sort_title { title.downcase }
      object_type { 'collection' }
      apo_druid { generate(:unique_druid) }
      projects { [] }
      tags { [] }
      tickets { [] }
      workflows { [] }
      access_rights { 'dark' }
    end

    initialize_with do
      {
        Search::Fields::ID => druid,
        Search::Fields::BARE_DRUID => DruidSupport.bare_druid_from(druid),
        Search::Fields::TITLE => title,
        Search::Fields::SORT_TITLE => sort_title,
        Search::Fields::OBJECT_TYPES => [object_type],
        Search::Fields::APO_DRUID => [apo_druid],
        Search::Fields::PROJECTS => projects,
        Search::Fields::PROJECTS_EXPLODED => explode_hierarchy(values: projects),
        Search::Fields::PROJECTS_HIERARCHICAL => explode_hierarchy(values: projects, as_hierarchical: true),
        Search::Fields::ALL_TAGS => tags,
        Search::Fields::OTHER_TAGS_EXPLODED => explode_hierarchy(values: tags),
        Search::Fields::OTHER_HIERARCHICAL_TAGS => explode_hierarchy(values: tags, as_hierarchical: true),
        Search::Fields::TICKETS => tickets,
        Search::Fields::WPS_WORKFLOWS => explode_hierarchy(values: workflows, delimiter: ':'),
        Search::Fields::WPS_HIERARCHICAL_WORKFLOWS => explode_hierarchy(values: workflows, as_hierarchical: true,
                                                                        delimiter: ':'),
        Search::Fields::ACCESS_RIGHTS => [access_rights],
        SolrTestFields::FULL_TITLE_UNSTEMMED => title,
        SolrTestFields::FULL_TITLE => title
      }
    end

    to_create do |solr_doc|
      Search::SolrFactory.call.add(solr_doc)
      Search::SolrFactory.call.commit
    end
  end

  factory :solr_admin_policy, class: 'Hash' do
    transient do
      druid { generate(:unique_druid) }
      sequence(:title) { |n| "Test APO #{n}" }
      apo_druid { generate(:unique_druid) }
    end

    initialize_with do
      {
        Search::Fields::ID => druid,
        Search::Fields::BARE_DRUID => DruidSupport.bare_druid_from(druid),
        Search::Fields::TITLE => title,
        Search::Fields::OBJECT_TYPES => ['APO'],
        Search::Fields::APO_DRUID => [apo_druid],
        SolrTestFields::FULL_TITLE_UNSTEMMED => title,
        SolrTestFields::FULL_TITLE => title
      }
    end

    to_create do |solr_doc|
      Search::SolrFactory.call.add(solr_doc)
      Search::SolrFactory.call.commit
    end
  end

  trait :with_projects do
    transient do
      projects { ['Project 1', 'Project 2 : Project 2a'] }
    end
  end

  trait :with_tags do
    transient do
      tags { ['Tag 1', 'Tag 2 : Tag 2a'] }
    end
  end

  trait :with_workflows do
    transient do
      workflows { ['accessionWF:shelve:completed', 'accessionWF:technical-metadata:skipped'] }
    end
  end
end

# This is similar to code in DSA AdministrativeTagIndexer.
def explode_hierarchy(values:, as_hierarchical: false, delimiter: ' : ')
  [].tap do |exploded_values|
    values.each do |value|
      value_parts = value.split(delimiter)
      1.upto(value_parts.count).each do |i|
        joined_parts = value_parts.take(i).join(delimiter)
        exploded_values << if as_hierarchical
                             leaf_or_branch_indicator = i == value_parts.count ? '-' : '+'
                             "#{i}|#{joined_parts}|#{leaf_or_branch_indicator}"
                           else
                             joined_parts
                           end
      end
    end
  end
end
