class AddEraToPacks < ActiveRecord::Migration[8.1]
  def change
    add_column :packs, :era, :string, null: false, default: "gx"
    add_check_constraint :packs, "era IN ('gx', '5ds', 'zexal', 'arcv')", name: "packs_era_check"
    change_column_null :packs, :source_revision, true
  end
end
