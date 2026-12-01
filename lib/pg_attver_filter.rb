# frozen_string_literal: true

# Removes pg_attver from a structure dump. PostgreSQL minor releases with attribute versioning (e.g., 16.16) give every
# column they create a pg_attver attribute option, which pg_dump writes as ALTER COLUMN ... SET (pg_attver=...).
# Servers without attribute versioning (e.g., CI's) reject those statements, and servers with it ignore them, so
# db/structure.sql leaves them out.
module PgAttverFilter
  COLUMN_OPTIONS = /\A(?<prefix>ALTER TABLE .+ ALTER COLUMN .+ SET \()(?<options>.+)(?<suffix>\);\n?)\z/

  # @param sql [String] a structure dump
  # @return [String] the dump without pg_attver; a statement that set only pg_attver is removed
  def self.call(sql)
    sql.each_line.filter_map do |line|
      match = COLUMN_OPTIONS.match(line)
      next line unless match

      # pg_dump separates the options with ", ".
      options = match[:options].split(', ').grep_v(/\Apg_attver=/)
      "#{match[:prefix]}#{options.join(', ')}#{match[:suffix]}" if options.any?
    end.join
  end

  # Prepended to ActiveRecord::Tasks::PostgreSQLDatabaseTasks, which writes db/structure.sql (e.g., after migrating).
  module StructureDump
    def structure_dump(filename, extra_flags)
      super
      File.write(filename, PgAttverFilter.call(File.read(filename)))
    end
  end
end
