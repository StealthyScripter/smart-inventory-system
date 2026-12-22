class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  # Arel emits ILIKE on PostgreSQL and LIKE on SQLite. Escape wildcard input
  # explicitly because the adapters have different default escape characters.
  def self.text_match(query, *columns)
    pattern = "%#{sanitize_sql_like(query, "!")}%"
    columns.map do |column|
      field = column.is_a?(Symbol) ? arel_table[column] : column
      field.matches(pattern, "!")
    end.reduce(:or)
  end
end
