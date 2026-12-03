# frozen_string_literal: true

module Elements
  module Forms
    # Text field for a date typed as YYYY-MM-DD, with the format in the label and checked by the browser.
    class DateFieldComponent < SdrViewComponents::Forms::TextFieldComponent
      FORMAT = 'YYYY-MM-DD'
      # Matches a month of 01-12 and a day of 01-31; impossible dates (e.g., 2026-02-30) are left to the form.
      PATTERN = '\d{4}-(0[1-9]|1[0-2])-(0[1-9]|[12]\d|3[01])'

      # Design standard deviation: FORM-5. The format is in the label, not help text, so the field's label
      # lines up with others in a row (e.g., the events filter).
      def initialize(label_text:, **)
        super(label_text: "#{label_text} (#{FORMAT})", **)
      end

      def input_args
        super.merge(pattern: PATTERN, autocomplete: 'off')
      end
    end
  end
end
