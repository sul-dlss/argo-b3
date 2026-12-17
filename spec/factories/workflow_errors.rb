# frozen_string_literal: true

FactoryBot.define do
  # A Process in error, as returned by Dor::Services::Client.objects.workflow_errors.
  factory :workflow_error, class: 'Dor::Services::Client::Objects::WorkflowError' do
    workflowName { 'accessionWF' }
    process { 'shelve' }
    version { 1 }
    errorMessage { 'Error: shelving failed' }
    datetime { '2026-11-25T18:04:00Z' }

    initialize_with { new(**attributes) }
    skip_create
  end
end
