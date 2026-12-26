class CreateStarterDeckReceipts < ActiveRecord::Migration[8.1]
  def change
    create_table :starter_deck_receipts do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.string :era, null: false
      t.datetime :created_at, null: false
      t.index %i[user_id era], unique: true
      t.check_constraint "era IN ('dm', 'gx', '5ds', 'zexal', 'arcv')", name: "starter_deck_receipts_era_check"
    end
  end
end
