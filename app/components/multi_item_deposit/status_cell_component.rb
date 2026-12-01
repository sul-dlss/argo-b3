# frozen_string_literal: true

module MultiItemDeposit
  # Renders the content of an Item Deposit's status cell in a summary table: its errors and warnings, or OK.
  class StatusCellComponent < ApplicationComponent
    # @param errors [Array<String>]
    # @param warnings [Array<String>]
    def initialize(errors:, warnings:)
      @errors = errors
      @warnings = warnings
      super()
    end

    attr_reader :errors, :warnings

    def errors_or_warnings?
      errors.any? || warnings.any?
    end
  end
end
