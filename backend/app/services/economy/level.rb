module Economy
  module Level
    DP_PER_LEVEL = 1200
    MAX = 99

    module_function

    def gained(user) = ((user.dp_earned - user.level_started_dp) / DP_PER_LEVEL).clamp(0, MAX - user.level)
  end
end
