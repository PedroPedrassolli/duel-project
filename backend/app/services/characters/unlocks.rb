module Characters
  module Unlocks
    module_function

    def keep(previous_order)
      now = Time.current
      rows = CharacterWin.where(wins: 1..).pluck(:user_id, :character).group_by(&:first).flat_map do |user_id, wins|
        lost(previous_order, wins.to_set(&:last)).map { |character| { user_id:, character:, created_at: now } }
      end
      CharacterUnlock.insert_all(rows, unique_by: %i[user_id character]) if rows.any?
      rows.size
    end

    def lost(previous_order, beaten)
      previous_order.each_cons(2).filter_map do |before, character|
        character if beaten.include?(before) && !open?(character, beaten)
      end
    end

    def open?(id, beaten)
      before = Roster.before(Roster.find(id))
      beaten.include?(id) || before.nil? || beaten.include?(before.id)
    end
  end
end
