module Economy
  class LevelRecount
    OLD_DP_PER_LEVEL = 300
    NOTE = "ajuste da regra de nível"

    def self.call(since:) = User.find_each { |user| new(user, since).call }

    def initialize(user, since)
      @user = user
      @since = since
    end

    def call
      after = earned_after
      start = (1 + ((@user.dp_earned - after) / OLD_DP_PER_LEVEL)).clamp(1, Level::MAX)
      level = (start + (after / Level::DP_PER_LEVEL)).clamp(1, Level::MAX)
      return @user.update!(level_started_dp: @user.dp_earned) if level < @user.level

      gained = level - @user.level
      @user.update!(level:, level_started_dp: @user.dp_earned - after + ((level - start) * Level::DP_PER_LEVEL))
      Ledger.post!(@user, DuelRewards::LEVEL_UP_DP * gained, reason: "level_up", key: "nivel:#{level}", note: NOTE) if gained.positive?
    end

    private

    def earned_after
      @user.dp_transactions.where(created_at: @since..).where("amount > 0").where.not(reason: Ledger::UNEARNED).sum(:amount)
    end
  end
end
