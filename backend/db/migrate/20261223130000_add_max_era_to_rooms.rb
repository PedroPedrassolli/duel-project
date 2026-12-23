class AddMaxEraToRooms < ActiveRecord::Migration[8.1]
  def change
    add_column :rooms, :max_era, :string
    add_check_constraint :rooms, "max_era IN ('gx', '5ds', 'zexal', 'arcv')", name: "rooms_max_era_check"
  end
end
