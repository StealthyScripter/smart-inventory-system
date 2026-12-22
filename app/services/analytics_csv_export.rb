class AnalyticsCsvExport
  def self.call(summary)
    rows = [["metric", "value"]]
    summary.each do |key, value|
      if value.is_a?(Hash)
        value.sort.each { |code, amount| rows << ["#{key}_#{code}", amount.to_d.to_s("F")] }
      else
        rows << [key, value]
      end
    end
    rows.map { |row| row.map { |value| value.to_s.gsub(",", " ") }.join(",") }.join("\n")
  end
end
