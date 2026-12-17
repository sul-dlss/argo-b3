# frozen_string_literal: true

# Proof of concept: helpers for the description field editor (app/views/descriptions).
module DescriptionsHelper
  # The index of an entry's fields in the submitted params (e.g., item[description_fields][title][<index>][value]).
  # Rails splits fields named with [] into hashes only by repeated keys, which merges entries of different shapes
  # (e.g., a title after a structured title), so each entry is indexed. Always 12 digits, so the description editor
  # can replace it in a copied template row without matching other numbers.
  # @return [Integer]
  def description_row_index
    SecureRandom.random_number(9 * (10**11)) + (10**11)
  end
end
