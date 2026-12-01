# frozen_string_literal: true

# Every task that writes db/structure.sql (e.g., db:migrate, db:rollback, db:schema:dump) leaves out pg_attver.
require Rails.root.join('lib/pg_attver_filter')

ActiveRecord::Tasks::PostgreSQLDatabaseTasks.prepend(PgAttverFilter::StructureDump)
