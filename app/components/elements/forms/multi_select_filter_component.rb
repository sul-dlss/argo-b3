# frozen_string_literal: true

module Elements
  module Forms
    # Multiple select with checkbox options (Tom Select), for filtering.
    class MultiSelectFilterComponent < SdrViewComponents::Forms::SelectFieldComponent
      # @param select_all [Boolean] whether the dropdown starts with a Select all option
      def initialize(select_all: true, **)
        @select_all = select_all
        super(**)
      end

      def input_args
        args = super
        data = { controller: 'checkbox-tom-select', checkbox_tom_select_select_all_value: @select_all }
        args.merge(multiple: true, data: data.merge(args.fetch(:data, {})))
      end

      # Rendered with the id Tom Select gives the label, so that a Turbo morph matches the label rather than adding
      # another while the select is in use.
      def label_args
        { id: "#{form.field_id(field_name)}-ts-label" }.merge(super)
      end
    end
  end
end
