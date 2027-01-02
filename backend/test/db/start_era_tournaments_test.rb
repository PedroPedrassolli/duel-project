require "test_helper"
require Rails.root.join("db/migrate/20261229120000_start_era_tournaments")

class StartEraTournamentsTest < ActiveSupport::TestCase
  let(:migration) { StartEraTournaments.new }

  def player(name, **attributes) = User.create!(email: "#{name}@example.com", password: "duelista123", nickname: name, age_group: "18+", **attributes)

  def pack(name, rule, era: "dm", sources: [])
    @code = @code.to_i + 1
    card = Card.create!(name: "Carta #{@code}", engine_code: @code, card_type: "Spell", source_revision: 1, era:)
    Pack.create!(name:, position: @code, price: 100, cards_per_pack: 5, availability: rule, sources:, era:).tap { |pack| pack.pack_cards.create!(card:, rarity: "common") }
  end

  def give(user, *packs) = CollectionCard.add!(user, packs.to_h { |pack| [ pack.pack_cards.sole.card_id, 1 ] })
  def open?(user, pack) = Shop::Availability.for(user.reload).of(pack.reload)[:available]

  it "o que já abriu pela regra antiga continua aberto, também o que recebeu cartas dele; o do dia da semana, não" do
    flag = pack("Bandeira", { regra: "qualquer", regras: [ { regra: "porcentagem_do_total", porcentagem: 60 }, { regra: "nivel", nivel: 50 } ] })
    level = pack("Nível", { regra: "nivel", nivel: 27 }, era: "gx")
    heir = pack("Herdeiro", { regra: "vitoria", personagem: "yugi" }, sources: [ "Nível" ])
    pack("Hoje", { regra: "dia", dia: Shop::Availability::DAYS[Time.current.wday], nivel_libera: 60 }, era: "5ds")
    collector, veteran, beginner = player("Colecionador"), player("Veterano", level: 30), player("Novato")
    give(collector, flag, level)
    give(beginner, flag)
    migration.keep_open_packs
    Pack.update_all(availability: { regra: "nivel", nivel: 90 })

    assert_equal [ [ flag.id ], [ level.id ], [] ], [ collector, veteran, beginner ].map { |user| user.reload.kept_pack_ids }
    assert_equal [ [ true, false, false ], [ false, true, true ], [ false, false, false ] ],
                 [ collector, veteran, beginner ].map { |user| [ flag, level, heir ].map { |pack| open?(user, pack) } }
  end

  it "os campeonatos já nascem com as vitórias de antes: DM e GX com todas, as outras com as da trilha da época" do
    user = player("Jaden")
    PlayerRecord.create!(user:, mission_wins: 17, mission_counts: { "varrida" => 1 })
    { "yusei" => 4, "jack" => 2, "yuya" => 1 }.each { |character, wins| user.character_wins.create!(character:, wins:) }
    user.mission_completions.create!(mission: "torneio_slifer_red", period: "once")
    2.times { migration.count_wins }

    counts = user.reload.player_record.mission_counts
    assert_equal({ "varrida" => 1, "batalha_da_cidade" => 17, "torneio_obelisk_blue" => 17, "copa_da_fortuna" => 6, "final_do_carnaval" => 0, "campeonato_de_maiami" => 1 },
                 counts.slice("varrida", "batalha_da_cidade", "torneio_obelisk_blue", "copa_da_fortuna", "final_do_carnaval", "campeonato_de_maiami"))
    assert_equal %w[batalha_da_cidade copa_da_fortuna reino_dos_duelistas torneio_ra_yellow torneio_slifer_red], user.mission_completions.pluck(:mission).sort
  end

  it "a migração usa os campeonatos da lista de missões, menos os do VRAINS, que nascem do zero" do
    listed = Economy::Missions.all.select { |mission| mission.dig("regra", "da_epoca") }.group_by { |mission| mission.dig("regra", "da_epoca") }

    assert_equal listed.except("vrains").transform_values { |missions| missions.pluck("id") }, StartEraTournaments::TOURNAMENTS
  end
end
