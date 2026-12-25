class PatientTrend
  def self.series(scope)
    scope.includes(:observation_reviews).reorder(:observed_at, :id).to_a.group_by(&:measurement_type).filter_map do |type, records|
      rows = records.select(&:numeric_value)
      next if rows.empty?
      selected = rows
      sampled = rows.size > 400
      if sampled
        width = (rows.size / 100.0).ceil
        selected = rows.each_slice(width).flat_map { |batch| [batch.first, batch.min_by(&:numeric_value), batch.max_by(&:numeric_value), batch.last].uniq }.sort_by { |row| [row.observed_at, row.id] }
      end
      { type: type, unit: rows.first.normalized_unit, rows: selected, count: rows.size, sampled: sampled }
    end
  end
end
