class AddUpcomingToCardsAndPacks < ActiveRecord::Migration[8.1]
  def change
    add_column :cards, :upcoming, :boolean, null: false, default: false
    add_column :packs, :upcoming, :boolean, null: false, default: false
  end
end
