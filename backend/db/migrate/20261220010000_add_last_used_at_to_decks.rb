class AddLastUsedAtToDecks < ActiveRecord::Migration[8.1]
  def change
    add_column :decks, :last_used_at, :datetime
  end
end
