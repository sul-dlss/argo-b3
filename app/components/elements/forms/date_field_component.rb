# frozen_string_literal: true

module Elements
  module Forms
    # Text field for a date typed as YYYY-MM-DD, with the format in the label and checked by the browser.
    # The date-picker controller adds a calendar (Material date picker); without JavaScript, it remains a text field.
    class DateFieldComponent < SdrViewComponents::Forms::TextFieldComponent
      FORMAT = 'YYYY-MM-DD'
      # Matches a month of 01-12 and a day of 01-31; impossible dates (e.g., 2026-02-30) are left to the form.
      PATTERN = '\d{4}-(0[1-9]|1[0-2])-(0[1-9]|[12]\d|3[01])'

      # Design standard deviation: FORM-5. The format is in the label, not help text, so the field's label
      # lines up with others in a row (e.g., the events filter).
      # @param picker [Boolean] whether the field gets the calendar (prototype: Date from is plain text)
      def initialize(label_text:, picker: true, **)
        @picker = picker
        super(label_text: "#{label_text} (#{FORMAT})", **)
      end

      def container_args
        return super unless @picker

        super.merge(data: { controller: 'date-picker', date_picker_format_value: FORMAT })
      end

      def input_args
        args = super.merge(pattern: PATTERN, autocomplete: 'off')
        @picker ? args.merge(data: { date_picker_target: 'input' }) : args
      end

      # ICON-1: the calendar button shows a Bootstrap Icon rather than the picker's own.
      def before_render
        return unless @picker

        with_additional_container_content do
          tag.template(helpers.icon(icon_classes: %w[bi bi-calendar3]), data: { date_picker_target: 'icon' })
        end
      end
    end
  end
end
