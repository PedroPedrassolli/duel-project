class AddVrains < ActiveRecord::Migration[8.1]
  ERAS = %w[dm gx 5ds zexal arcv].freeze
  COLUMNS = { cards: "era", packs: "era", rooms: "max_era", starter_deck_receipts: "era" }.freeze

  def up
    add_column :cards, :link, :integer
    add_column :cards, :arrows, :integer
    add_column :matches, :links, :boolean, default: false, null: false
    check(ERAS + [ "vrains" ])
  end

  def down
    check(ERAS)
    remove_column :matches, :links
    remove_columns :cards, :link, :arrows
  end

  private

  def check(eras)
    COLUMNS.each do |table, column|
      name = "#{table}_#{column}_check"
      remove_check_constraint(table, name:)
      add_check_constraint(table, "#{column} IN (#{eras.map { |era| "'#{era}'" }.join(", ")})", name:)
    end
  end
end
