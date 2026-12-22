class AddEraAndPendulumToCards < ActiveRecord::Migration[8.1]
  def change
    change_table :cards, bulk: true do |t|
      t.string :era, null: false, default: "gx"
      t.integer :scale
      t.text :pendulum_text
      t.text :pendulum_text_pt
      t.integer :source_page
    end
    add_check_constraint :cards, "era IN ('gx', '5ds', 'zexal', 'arcv')", name: "cards_era_check"
    change_column_null :cards, :source_revision, true
  end
end
