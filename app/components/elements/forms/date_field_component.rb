# frozen_string_literal: true

module Elements
  module Forms
    # Text field for a date typed as YYYY-MM-DD, with the format as help text and checked by the browser.
    # The date-picker controller adds a calendar (Material date picker); without JavaScript, it remains a text field.
    class DateFieldComponent < SdrViewComponents::Forms::TextFieldComponent
      FORMAT = 'YYYY-MM-DD'
      # Matches a month of 01-12 and a day of 01-31; impossible dates (e.g., 2026-02-30) are left to the form.
      PATTERN = '\d{4}-(0[1-9]|1[0-2])-(0[1-9]|[12]\d|3[01])'

      def initialize(**)
        super(help_text: "Format: #{FORMAT}", **)
      end

      def container_args
        super.merge(data: { controller: 'date-picker', date_picker_format_value: FORMAT })
      end

      def input_args
        super.merge(pattern: PATTERN, autocomplete: 'off', data: { date_picker_target: 'input' })
      end

      # ICON-1: the calendar button shows a Bootstrap Icon rather than the picker's own.
      def before_render
        with_additional_container_content do
          tag.template(helpers.icon(icon_classes: %w[bi bi-calendar3]), data: { date_picker_target: 'icon' })
        end
      end
    end
  end
end
