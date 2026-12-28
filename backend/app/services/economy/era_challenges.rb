module Economy
  module EraChallenges
    FIRST = 201
    OLD_DECK = "um deck só com cartas de DM e GX".freeze

    LIST = [
      [ "Invocar 4 monstros Sincro do Extra Deck num duelo", :always, ->(duel) { duel.count("synchro_summons") >= 4 } ],
      [ "Invocar 4 monstros Xyz do Extra Deck num duelo", :always, ->(duel) { duel.count("xyz_summons") >= 4 } ],
      [ "Invocar 8 monstros do Extra Deck num duelo", :always, ->(duel) { duel.count("extra_summons") >= 8 } ],
      [ "Fazer Invocação-Fusão, Sincro e Xyz no mesmo duelo e vencer", :win,
        ->(duel) { %w[fusion_summons synchro_summons xyz_summons].all? { |name| duel.count(name).positive? } } ],
      [ "Vencer um duelista do 5D's com #{OLD_DECK}", :win, ->(duel) { duel.era_win.fits?("contra_era" => "5ds", "deck_ate" => "gx") } ],
      [ "Vencer um duelista do ZEXAL com #{OLD_DECK}", :win, ->(duel) { duel.era_win.fits?("contra_era" => "zexal", "deck_ate" => "gx") } ],
      [ "Vencer um duelista do Arc-V com #{OLD_DECK}", :win, ->(duel) { duel.era_win.fits?("contra_era" => "arcv", "deck_ate" => "gx") } ],
      [ "Vencer o Yugi em até 10 turnos com um deck do Arc-V", :win, ->(duel) { duel.era_win.fits?("contra" => "yugi", "deck_da_era" => "arcv", "turnos" => 10) } ],
      [ "Vencer com 10 cartas de cada época no deck", :win, ->(duel) { duel.era_win.fits?("cartas_de_cada_era" => 10) } ],
      [ "Vencer um duelista do Arc-V sem cartas no Extra Deck", :win, ->(duel) { duel.extra.empty? && duel.era_win.fits?("contra_era" => "arcv") } ],
      [ "Vencer com um deck só com monstros Pêndulo", :win,
        ->(duel) { duel.monsters.any? && duel.monsters.all? { |card| card.monster_types.include?("Pendulum") } } ],
      [ "Vencer Leo Akaba", :win, ->(duel) { duel.era_win.fits?("contra" => "leo_akaba") } ]
    ].each_with_index.map { |(label, scope, check), index| { number: FIRST + index, label:, scope:, check: } }.freeze
  end
end
