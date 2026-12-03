# frozen_string_literal: true

# Concern for forms that take the SDRO JIRA ticket recording a request (e.g., to decommission an item).
module JiraTicketFormConcern
  extend ActiveSupport::Concern

  JIRA_TICKET_FORMAT = /\ASDRO-\d+\z/

  included do
    # The ticket key (e.g., "SDRO-123"); a bare number (e.g., "123") is taken as an SDRO ticket.
    attribute :jira_ticket, :string
    normalizes :jira_ticket, with: lambda { |value|
      ticket = value.strip.upcase.presence
      ticket&.match?(/\A\d+\z/) ? "SDRO-#{ticket}" : ticket
    }
    validates :jira_ticket, presence: true
    # A plain string rather than a proc, since a proc option cannot be serialized by FormErrorsSerializer.
    # Shown as is under the field, so it is a sentence rather than the end of a full message.
    validates :jira_ticket, format: { with: JIRA_TICKET_FORMAT,
                                      message: 'Must be "SDRO-" followed by a number, e.g., "SDRO-123"' },
                            allow_blank: true
  end
end
