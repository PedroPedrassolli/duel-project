class AddPendulumToMatches < ActiveRecord::Migration[8.1]
  def change
    add_column :matches, :pendulum, :boolean, null: false, default: false
  end
end
