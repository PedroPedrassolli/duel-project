class AddDmToEraChecks < ActiveRecord::Migration[8.1]
  COLUMNS = { cards: "era", packs: "era", rooms: "max_era" }.freeze
  OLD = "'gx', '5ds', 'zexal', 'arcv'".freeze

  def up = change_checks("'dm', #{OLD}")
  def down = change_checks(OLD)

  private

  def change_checks(eras)
    COLUMNS.each do |table, column|
      name = "#{table}_#{column}_check"
      remove_check_constraint(table, name:)
      add_check_constraint(table, "#{column} IN (#{eras})", name:)
    end
  end
end
