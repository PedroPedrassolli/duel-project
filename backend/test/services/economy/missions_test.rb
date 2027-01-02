require "test_helper"

class Economy::MissionsTest < ActiveSupport::TestCase
  include OpenVrains

  SUNDAY = Time.zone.local(2026, 11, 15, 12)
  PRIZES = [ "Toon Kingdom", "Gemini Summoner", "Illusion Gate", "Sabatiel - The Philosopher's Stone", "Raigeki", "Pot of Greed", "Monster Reborn" ].freeze

  let(:user) { User.create!(email: "jaden@example.com", password: "duelista123", nickname: "Jaden", age_group: "18+") }
  let(:missions) { Economy::Missions.new(user) }

  before do
    Card.insert_all!(PRIZES.each_with_index.map { |name, code| { engine_code: code + 1, name:, card_type: "Spell", monster_types: [], source_revision: 1 } })
  end

  def pack(name, mission)
    Pack.create!(name:, position: 1, price: 100, cards_per_pack: 5, availability: { regra: "missao", missao: mission }).tap do |pack|
      pack.pack_cards.create!(card: Card.first, rarity: "common")
    end
  end

  def played(result = :win, at: Time.current)
    match = Match.create!(mode: "1x1", banlist: true, destiny_draw: false, seed: [ 1, 2, 3, 4 ], started_at: at - 10.minutes, finished_at: at,
                          status: "finished", winner_team: result == :loss ? 1 : 0)
    match.players.create!(user:, team: 0, seat: 0, deck: {}, mission_win: result == :win)
    PlayerRecord.count_mission!(user, result: result == :loss ? :loss : :win, counts: result == :win)
    match
  end

  def award(count = 1, **options) = Array.new(count) { Economy::Missions.new(user).award(played(**options)) }.last
  def state(id) = Economy::Missions.new(user).progress.find { |mission| mission[:id] == id }

  it "toda época tem três campeonatos, e o maior pede menos onde há menos rivais" do
    tournaments = Economy::Missions.all.select { |mission| mission.dig("regra", "da_epoca") }.group_by { |mission| mission["regra"]["da_epoca"] }

    assert_equal Card::ERAS, tournaments.keys
    assert_equal [ [ 5, 10, 20 ], [ 5, 10, 20 ], [ 5, 10, 15 ], [ 5, 10, 15 ], [ 5, 10, 15 ], [ 5, 10, 15 ] ],
                 tournaments.values.map { |list| list.map { |mission| mission["objetivo"]["vitorias_na_regra"] } }
    assert_equal "Torneio Slifer Vermelho", Economy::Missions.name_of("torneio_slifer_red")
  end

  it "campeonato: a vitória que faltava conclui, uma vez só, e a missão diz os pacotes que ela abre" do
    pack("Power of the Heroes", "torneio_slifer_red")
    pack("Sorte", "torneio_slifer_red")
    travel_to(Time.zone.local(2026, 11, 18, 12)) do
      assert_empty award(4, at: 2.days.ago)
      assert_equal({ progress: 4, target: 5, done: false, goal: "Vencer 5 duelos do GX", reward: "Abre Poder dos Heróis e Sorte na loja", era: "gx" },
                   state("torneio_slifer_red").slice(:progress, :target, :done, :goal, :reward, :era))

      assert_includes award(at: 2.days.ago), { name: "Torneio Slifer Vermelho", card: nil }
      assert_empty award(at: 2.days.ago)
      assert_equal [ 5, true, false ], state("torneio_slifer_red").values_at(:progress, :done, :repeats)
      assert_equal [ 6, 10 ], state("torneio_ra_yellow").values_at(:progress, :target)
      assert_equal 0, state("reino_dos_duelistas")[:progress]
    end
  end

  it "campeonato de domingo: 5 vitórias no mesmo domingo; as de outro dia não contam" do
    travel_to(SUNDAY - 1.day) do
      award(5)
      assert_equal 0, state("campeonato_de_domingo")[:progress]
    end
    travel_to(SUNDAY) do
      assert_equal 0, state("campeonato_de_domingo")[:progress]
      assert_empty award(4).pluck(:name) & [ "Campeonato de domingo" ]
      assert_includes award.pluck(:name), "Campeonato de domingo"
    end
  end

  it "carta da semana: 5 vitórias na semana dão a carta da vez, uma por semana, na ordem" do
    travel_to(SUNDAY - 3.days) do
      award(4)
      assert_equal({ name: "Carta da semana", card: "Toon Kingdom" }, award.find { |mission| mission[:name] == "Carta da semana" })
      assert_empty award
      assert_equal [ 5, true, true ], state("carta_da_semana").values_at(:progress, :done, :repeats)
    end
    travel_to(SUNDAY + 3.days) do
      assert_equal [ 0, false ], state("carta_da_semana").values_at(:progress, :done)
      assert_equal "Gemini Summoner", award(5).find { |mission| mission[:name] == "Carta da semana" }[:card]
    end
    assert_equal [ 1, 1 ], user.collection_cards.joins(:card).where(cards: { name: [ "Toon Kingdom", "Gemini Summoner" ] }).pluck(:quantity)
  end

  it "visitante do abismo: cada 10 vitórias seguidas dão uma carta sorteada; a derrota zera" do
    travel_to(Time.zone.local(2026, 11, 2, 12)) { award(9) }
    travel_to(Time.zone.local(2026, 11, 3, 12)) do
      played(:loss)
      award(4)
      played(:uncounted)
      assert_equal [ 4, 10 ], state("visitante_do_abismo").values_at(:progress, :target)
    end
    travel_to(Time.zone.local(2026, 11, 4, 12)) do
      assert_empty award(5).pluck(:name) & [ "Visitante do abismo" ]
      prize = award.find { |mission| mission[:name] == "Visitante do abismo" }

      assert_includes PRIZES.last(5), prize[:card]
      assert_equal 0, state("visitante_do_abismo")[:progress]
      assert_match(/\ADá uma carta sorteada entre Illusion Gate, .* e Monster Reborn\z/, state("visitante_do_abismo")[:reward])
    end
  end

  it "torneio continua contando as vitórias depois que os duelos saem do banco" do
    travel_to(Time.zone.local(2026, 11, 2, 12)) { award(4) }
    travel_to(Time.zone.local(2026, 11, 12, 12)) do
      Matches::Cleanup.call

      assert_equal 0, Match.count
      assert_equal [ 4, false ], state("torneio_slifer_red").values_at(:progress, :done)
      assert_includes award.pluck(:name), "Torneio Slifer Vermelho"
    end
  end

  it "missão concluída mostra a barra cheia, mesmo quando a contagem de agora é menor" do
    travel_to(SUNDAY) { award(5) }
    travel_to(SUNDAY + 1.day) do
      assert_equal [ 5, 5, true ], state("campeonato_de_domingo").values_at(:progress, :target, :done)
    end
    MissionCompletion.create!(user:, mission: "torneio_obelisk_blue", period: Economy::Missions::ONCE)

    assert_equal [ 20, 20, true ], state("torneio_obelisk_blue").values_at(:progress, :target, :done)
  end

  it "a carta da semana chega às cartas do 5D's, do ZEXAL, do Arc-V e do VRAINS sem tirar nenhuma do jogo de referência" do
    eras = %w[novas_eras vrains].flat_map { |file| YAML.safe_load_file(Rails.root.join("db/seeds/jogo/#{file}.yml")) }.to_h { |card| card.values_at("nome", "era") }
    turns = Economy::Missions.all.find { |mission| mission["id"] == "carta_da_semana" }.dig("premio", "carta_da_vez")

    assert_equal({ nil => 13, "5ds" => 4, "zexal" => 4, "arcv" => 4, "vrains" => 5 }, turns.map { |name| eras[name] }.tally)
    assert_equal [ nil ], turns.first(7).map { |name| eras[name] }.uniq
  end

  describe "Fora de época" do
    let(:new_card) { Card.create!(engine_code: 90, name: "Stardust Dragon", source_revision: 1, era: "5ds") }
    let(:other_card) { Card.create!(engine_code: 91, name: "Junk Warrior", source_revision: 1, era: "5ds") }

    before do
      pack = Pack.create!(name: "Sucata", position: 101, price: 250, cards_per_pack: 5, era: "5ds")
      [ new_card, other_card ].each { |card| pack.pack_cards.create!(card:, rarity: "ultra_rare") }
    end

    def beat(character, codes: [ 1 ], turn: 6)
      match = played
      match.update!(turn:)
      match.players.create!(team: 1, seat: 1, deck: {}, character:)
      match.players.first.update!(deck: { main: codes })
      Economy::Missions.new(user).award(match.reload)
    end

    it "3 vitórias com deck velho contra o 5D's dão uma Ultra rara que o jogador ainda não tem, uma vez só" do
      CollectionCard.add!(user, { new_card.id => 1 })
      2.times { beat("trudge") }
      beat("trudge", codes: [ 1, 90 ])
      beat("yugi")

      assert_equal({ progress: 2, target: 3, done: false, goal: "Vencer 3 duelistas do 5D's com um deck só com cartas de DM e GX",
                     reward: "Dá uma Ultra rara do 5D's", eras: true },
                   state("antes_da_estrada").slice(:progress, :target, :done, :goal, :reward, :eras))
      assert_includes beat("leo"), { name: "Antes da estrada", card: "Junk Warrior" }
      assert_empty beat("leo").pluck(:name) & [ "Antes da estrada" ]
      assert_equal [ 3, true ], state("antes_da_estrada").values_at(:progress, :done)
    end

    it "deck só do DM contra o GX e deck velho contra o ZEXAL também pagam uma Ultra rara da época vencida" do
      codes = %w[dm gx zexal].each_with_index.to_h { |era, index| [ era, Card.create!(engine_code: 80 + index, name: "Carta #{era}", source_revision: 1, era:) ] }
      codes.values_at("gx", "zexal").each { |card| new_card.pack_cards.sole.pack.pack_cards.create!(card:, rarity: "ultra_rare") }
      beat("chumley", codes: [ codes["gx"].engine_code ])
      assert_equal 0, state("antes_da_academia")[:progress]

      won = Array.new(3) { beat("chumley", codes: [ codes["dm"].engine_code ]) }.last + Array.new(3) { beat("bronk", codes: [ codes["gx"].engine_code ]) }.last
      assert_equal [ { name: "Antes da Academia", card: "Carta gx" }, { name: "Antes dos Números", card: "Carta zexal" } ],
                   won.select { |mission| mission[:name].start_with?("Antes") }
    end

    it "quem já tem todas ganha uma repetida; a de qualquer época diz isso; e a Varrida libera o pacote" do
      CollectionCard.add!(user, { new_card.id => 1, other_card.id => 1 })
      3.times { beat("trudge") }
      Card.create!(engine_code: 92, name: "Odd-Eyes", source_revision: 1, era: "arcv")

      assert_equal [ 1, 2 ], user.collection_cards.where(card: [ new_card, other_card ]).pluck(:quantity).sort
      assert_equal "Dá uma Super rara das épocas novas", state("de_ponta_a_ponta")[:reward]
      assert_empty beat("tea", codes: [ 92 ], turn: 8).pluck(:name) & [ "Varrida" ]
      assert_includes beat("tea", codes: [ 92 ], turn: 7), { name: "Varrida", card: nil }
    end

    it "a de qualquer época sorteia entre as Super raras de todas as épocas novas, e pede 4 cartas de cada uma das seis épocas" do
      open_vrains
      codes = Card::ERAS.each_with_index.map { |era, index| Card.create!(engine_code: 200 + index, name: "Carta #{era}", source_revision: 1, era:).engine_code }
      prize = Card.create!(engine_code: 100, name: "Utopia", source_revision: 1, era: "zexal")
      new_card.pack_cards.sole.pack.pack_cards.create!(card: prize, rarity: "super_rare")

      assert_empty beat("yugi", codes: codes * 3).pluck(:name) & [ "De ponta a ponta" ]
      assert_equal "Vencer com 4 cartas de cada época no deck", state("de_ponta_a_ponta")[:goal]
      assert_includes beat("yugi", codes: codes * 4), { name: "De ponta a ponta", card: "Utopia" }
    end

    it "com o VRAINS fechado, a de qualquer época pede 5 cartas de cada uma das cinco, e as do VRAINS nem contam nem aparecem" do
      codes = Card::ERAS.without("vrains").each_with_index.map { |era, index| Card.create!(engine_code: 200 + index, name: "Carta #{era}", source_revision: 1, era:).engine_code }
      new_card.pack_cards.sole.update!(rarity: "super_rare")

      assert_equal "Vencer com 5 cartas de cada época no deck", state("de_ponta_a_ponta")[:goal]
      assert_empty beat("yugi", codes: codes * 4).pluck(:name) & [ "De ponta a ponta" ]
      assert_includes beat("yugi", codes: codes * 5), { name: "De ponta a ponta", card: "Stardust Dragon" }
      assert_empty Economy::Missions.new(user).progress.pluck(:id) & %w[copa_do_duelo_rapido cacada_aos_ignis final_do_link_vrains sem_fio desconectado sinal_do_futuro]
      5.times { beat("playmaker") }
      assert_empty user.player_record.mission_counts.keys & %w[copa_do_duelo_rapido sem_fio]
    end

    it "contra o Playmaker com deck velho, a Desconectado; contra o GX em até 7 turnos com um deck do VRAINS, a Sinal do futuro" do
      open_vrains
      pack = Pack.create!(name: "Rede", position: 102, price: 250, cards_per_pack: 5, era: "vrains")
      [ [ 210, "Linkuriboh", "ultra_rare" ], [ 211, "Honeybot", "super_rare" ] ].each do |engine_code, name, rarity|
        pack.pack_cards.create!(card: Card.create!(engine_code:, name:, source_revision: 1, era: "vrains"), rarity:)
      end

      assert_empty beat("playmaker", codes: [ 210 ]).pluck(:name) & [ "Desconectado" ]
      assert_includes beat("playmaker"), { name: "Desconectado", card: "Linkuriboh" }
      assert_empty beat("chumley", codes: [ 210 ], turn: 8).pluck(:name) & [ "Sinal do futuro" ]
      assert_includes beat("chumley", codes: [ 210 ], turn: 7), { name: "Sinal do futuro", card: "Honeybot" }
    end

    it "Fora de época fecha linhas de três, com o VRAINS fechado ou aberto" do
      shown = -> { Economy::Missions.new(user).progress.count { |mission| mission[:eras] } }

      assert_equal 6, shown.call
      open_vrains
      assert_equal 9, shown.call
    end

    it "contra o VRAINS: 5 vitórias abrem a Copa do Duelo Rápido, e 3 com deck velho, a Sem fio" do
      open_vrains
      won = Array.new(5) { beat("hanoi").pluck(:name) }

      assert_equal [ [], [], [ "Sem fio" ], [], [ "Copa do Duelo Rápido" ] ], won.map { |names| names & [ "Sem fio", "Copa do Duelo Rápido" ] }
      assert_equal [ 5, 10 ], state("cacada_aos_ignis").values_at(:progress, :target)
    end
  end
end
