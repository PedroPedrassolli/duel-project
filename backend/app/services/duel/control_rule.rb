module Duel
  module ControlRule
    module_function

    def for(code)
      script = Engine.scripts.read("c#{code}.lua").to_s
      return "battle_end" if script.match?(/GetControl\([^)]*PHASE_BATTLE/)
      return "next_end_phase" if script.match?(/GetControl\([^)]*PHASE_END,\s*[a-z]/)
      return "end_phase" if script.match?(/GetControl\([^)]*PHASE_END/)

      "while_source" if script.include?("EFFECT_SET_CONTROL")
    end
  end
end
