class AddSleeveToDecks < ActiveRecord::Migration[8.1]
  def change
    add_column :decks, :sleeve, :string, null: false, default: "original"
  end
end
