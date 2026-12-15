class AddLcpPartsToWebVitals < ActiveRecord::Migration[8.1]
  PARTS = %i[lcp_load_delay lcp_load_time].freeze

  def change
    PARTS.each do |column|
      add_column :web_vitals, column, :integer
      add_check_constraint :web_vitals, "#{column} >= 0 AND #{column} <= 60000", name: "web_vitals_#{column}_check"
    end
  end
end
