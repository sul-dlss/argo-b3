# frozen_string_literal: true

module Edit
  # Component for choosing the additional recipients of a Single-Object Deposit's or Multi-Item Deposit's
  # Notifications: other Argo users, found by name or SUNet ID, with options loaded as the user types.
  # The form's object must include DepositRecipientsFormConcern.
  class DepositRecipientsComponent < ApplicationComponent
    # @param options [Array<Array(String, Integer)>] [label, id] pairs for the chosen recipients
    # @param help_text [String, nil] help text, if not the default (for a Single-Object Deposit)
    def initialize(form:, options:, container_classes: 'mb-3', label_classes: nil, help_text: nil)
      @form = form
      @options = options
      @help_text = help_text
      @container_classes = container_classes
      @label_classes = label_classes
      super()
    end

    attr_reader :form, :options, :container_classes, :label_classes

    def help_text
      @help_text || t('edit.deposit_recipients.help_text')
    end

    def input_data
      {
        controller: 'tom-select',
        tom_select_url_value: user_options_path,
        # Users have no default options, so nothing is loaded until the user types.
        tom_select_load_blank_value: false,
        tom_select_placeholder_value: t('edit.deposit_recipients.placeholder')
      }
    end
  end
end
