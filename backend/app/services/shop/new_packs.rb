module Shop
  module NewPacks
    module_function

    def during(match)
      before = open_packs(match)
      yield
      open_packs(match).each do |player, packs|
        opened = packs - before.fetch(player)
        player.update!(rewards: player.rewards.to_h.merge(packs: opened.map(&:title))) if opened.any?
      end
    end

    def open_packs(match)
      players = match.players.select(&:user_id)
      users = User.where(id: players.map(&:user_id)).index_by(&:id)
      players.select { |player| users.key?(player.user_id) }.index_with { |player| Availability.open_packs(users[player.user_id]) }
    end
  end
end
