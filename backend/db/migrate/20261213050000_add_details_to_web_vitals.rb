class AddDetailsToWebVitals < ActiveRecord::Migration[8.1]
  PARTS = %i[ttfb_wait ttfb_dns ttfb_connection ttfb_request lcp_render].freeze
  TARGETS = %i[lcp_target cls_target].freeze

  def change
    add_column :web_vitals, :navigation, :string
    PARTS.each { |column| add_column :web_vitals, column, :integer }
    TARGETS.each { |column| add_column :web_vitals, column, :string }
    add_check_constraint :web_vitals, "navigation IN ('navigate', 'reload', 'back-forward', 'back-forward-cache', 'prerender', 'restore')",
                         name: "web_vitals_navigation_check"
    PARTS.each { |column| add_check_constraint :web_vitals, "#{column} >= 0 AND #{column} <= 60000", name: "web_vitals_#{column}_check" }
    TARGETS.each { |column| add_check_constraint :web_vitals, "char_length(#{column}) <= 120", name: "web_vitals_#{column}_check" }
  end
end
