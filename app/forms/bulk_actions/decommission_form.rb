# frozen_string_literal: true

module BulkActions
  # Form for the decommission bulk action.
  class DecommissionForm < BasicForm
    include JiraTicketFormConcern
  end
end
