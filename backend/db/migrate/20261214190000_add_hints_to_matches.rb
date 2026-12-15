class AddHintsToMatches < ActiveRecord::Migration[8.1]
  def change
    add_column :matches, :hints, :jsonb, default: [], null: false
  end
end
