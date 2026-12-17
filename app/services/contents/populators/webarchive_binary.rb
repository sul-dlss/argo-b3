# frozen_string_literal: true

module Contents
  module Populators
    # Populates an existing Content with a file Resource per file, as ObjectType does, except that files are
    # preserved and shelved (to web-archiving-stacks) but not published (see Contents::SeparateShelve).
    class WebarchiveBinary < ObjectType
      SHELVED = { preserve: true, shelve: true, publish: false }.freeze

      private

      # A dark object's files are unshelved, since cocina requires it.
      def file_attributes(content_file_binary)
        return super if dark?

        super.merge(SHELVED)
      end
    end
  end
end
