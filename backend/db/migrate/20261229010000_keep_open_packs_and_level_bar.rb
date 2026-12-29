class KeepOpenPacksAndLevelBar < ActiveRecord::Migration[8.1]
  OLD_COST = 1_200

  def up
    add_column :users, :kept_pack_ids, :bigint, array: true, null: false, default: []
    User.reset_column_information
    keep_open_packs
    keep_level_bar
  end

  def down
    remove_column :users, :kept_pack_ids
  end

  def keep_open_packs
    User.find_each do |user|
      shop = Shop::Availability.for(user).at(day: nil)
      open = Pack.on_sale.select { |pack| shop.of(pack)[:available] }
      user.update_columns(kept_pack_ids: user.kept_pack_ids | open.pluck(:id))
    end
  end

  def keep_level_bar
    User.where(level: ...Economy::Level::MAX).find_each do |user|
      done = user.dp_earned - user.level_started_dp
      user.update_columns(level_started_dp: user.dp_earned - (done * Economy::Level.cost(user.level) / OLD_COST))
    end
  end
end
