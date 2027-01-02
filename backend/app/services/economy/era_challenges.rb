module Economy
  module EraChallenges
    FIRST = 201
    OLD_DECK = "um deck só com cartas de DM e GX".freeze
    NUMBER = /\ANumber /
    TALKER = /code Talker/i

    def self.summon(cards, label) = [ "Invocar #{label} e vencer", :win, ->(duel) { (cards - duel.summoned).empty? } ]
    def self.each_era(cards) = [ "Vencer com #{cards} cartas de cada época no deck", :win, ->(duel) { duel.era_win.fits?("cartas_de_cada_era" => cards) } ]
    def self.only(race, label) = [ "Vencer com um deck só com monstros do tipo #{label}", :win, ->(duel) { duel.monsters.any? && duel.monsters.all? { |card| card.race == race } } ]

    ERAS = [
      [ "Invocar 4 monstros Sincro do Extra Deck num duelo", :always, ->(duel) { duel.count("synchro_summons") >= 4 } ],
      [ "Invocar 4 monstros Xyz do Extra Deck num duelo", :always, ->(duel) { duel.count("xyz_summons") >= 4 } ],
      [ "Invocar 8 monstros do Extra Deck num duelo", :always, ->(duel) { duel.count("extra_summons") >= 8 } ],
      [ "Fazer Invocação-Fusão, Sincro e Xyz no mesmo duelo e vencer", :win,
        ->(duel) { %w[fusion_summons synchro_summons xyz_summons].all? { |name| duel.count(name).positive? } } ],
      [ "Vencer um duelista do 5D's com #{OLD_DECK}", :win, ->(duel) { duel.era_win.fits?("contra_era" => "5ds", "deck_ate" => "gx") } ],
      [ "Vencer um duelista do ZEXAL com #{OLD_DECK}", :win, ->(duel) { duel.era_win.fits?("contra_era" => "zexal", "deck_ate" => "gx") } ],
      [ "Vencer um duelista do Arc-V com #{OLD_DECK}", :win, ->(duel) { duel.era_win.fits?("contra_era" => "arcv", "deck_ate" => "gx") } ],
      [ "Vencer o Yugi em até 10 turnos com um deck do Arc-V", :win, ->(duel) { duel.era_win.fits?("contra" => "yugi", "deck_da_era" => "arcv", "turnos" => 10) } ],
      [ *each_era(8), { before_vrains: %i[label scope check].zip(each_era(10)).to_h } ],
      [ "Vencer um duelista do Arc-V sem cartas no Extra Deck", :win, ->(duel) { duel.extra.empty? && duel.era_win.fits?("contra_era" => "arcv") } ],
      [ "Vencer com um deck só com monstros Pêndulo", :win,
        ->(duel) { duel.monsters.any? && duel.monsters.all? { |card| card.monster_types.include?("Pendulum") } } ],
      [ "Vencer Leo Akaba", :win, ->(duel) { duel.era_win.fits?("contra" => "leo_akaba") } ],
      summon([ "Stardust Dragon" ], "Dragão da Poeira Estelar"),
      summon([ "Shooting Star Dragon" ], "Dragão da Explosão Estelar"),
      summon([ "Stardust Dragon", "Red Dragon Archfiend" ], "Dragão da Poeira Estelar e Dragão Vermelho Arquidemônio no mesmo duelo"),
      [ "Invocar um Imortal Terrestre e vencer", :win, ->(duel) { duel.summoned.any? { |name| name.start_with?("Earthbound Immortal") } } ],
      only("Psychic", "Psíquico"),
      summon([ "Number 39: Utopia" ], "Número 39: Utopia"),
      summon([ "Number C39: Utopia Ray" ], "Número C39: Raio Utopia"),
      [ "Invocar três monstros \"Número\" diferentes no mesmo duelo e vencer", :win, ->(duel) { duel.summoned.grep(NUMBER).size >= 3 } ],
      summon([ "Galaxy-Eyes Photon Dragon" ], "Dragão de Fóton de Olhos das Galáxias"),
      summon([ "Odd-Eyes Pendulum Dragon" ], "Dragão Pêndulo de Olhos Anômalos"),
      [ "Invocar 6 monstros com Invocação-Pêndulo num duelo", :always, ->(duel) { duel.count("pendulum_summons") >= 6 } ],
      summon([ "Dark Rebellion Xyz Dragon", "Clear Wing Synchro Dragon" ], "Dragão Xyz da Rebelião Negra e Dragão Sincro de Asas Transparentes no mesmo duelo"),
      only("Wyrm", "Wyrm"),
      [ "Vencer um duelista do GX com um deck só com cartas de DM", :win, ->(duel) { duel.era_win.fits?("contra_era" => "gx", "deck_ate" => "dm") } ]
    ].freeze
    VRAINS = [
      [ "Invocar 5 monstros Link do Extra Deck num duelo", :always, ->(duel) { duel.count("link_summons") >= 5 } ],
      [ "Invocar 3 monstros Link do Extra Deck no mesmo turno", :always, ->(duel) { duel.count("max_turn_links") >= 3 } ],
      [ "Ter um monstro em cada zona que um Link seu aponta, duas ou mais", :always, ->(duel) { duel.count("max_pointed_monsters") >= 2 } ],
      [ "Invocar um monstro com Link 4 ou mais e vencer", :win, ->(duel) { duel.count("biggest_link") >= 4 } ],
      summon([ "Decode Talker" ], "Decodificar Transmissor"),
      summon([ "Borreload Dragon" ], "Dragão Callibregado"),
      [ "Invocar três \"Transmissor\" diferentes no mesmo duelo e vencer", :win, ->(duel) { duel.summoned.grep(TALKER).size >= 3 } ],
      only("Cyberse", "Ciberso"),
      [ "Vencer um duelista do VRAINS com #{OLD_DECK}", :win, ->(duel) { duel.era_win.fits?("contra_era" => "vrains", "deck_ate" => "gx") } ],
      [ "Vencer Playmaker", :win, ->(duel) { duel.era_win.fits?("contra" => "playmaker") } ]
    ].freeze

    LIST = (ERAS + VRAINS.map { |challenge| [ *challenge, { era: VrainsEra::ID } ] })
           .each_with_index.map { |(label, scope, check, extra), index| { number: FIRST + index, label:, scope:, check:, **extra.to_h } }.freeze
  end
end
