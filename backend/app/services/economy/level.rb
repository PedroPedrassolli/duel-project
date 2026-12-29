module Economy
  module Level
    BASE_DP = 1_000
    STEP_DP = 100
    PRIZE_PERCENT = 10
    MAX = 99

    module_function

    def cost(level) = BASE_DP + (STEP_DP * level)
    def prize(level) = cost(level) * PRIZE_PERCENT / 100

    def climbed(user)
      left = user.dp_earned - user.level_started_dp
      (user.level...MAX).take_while { |level| (left -= cost(level)) >= 0 }
    end
  end
end
