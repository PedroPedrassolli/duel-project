require "test_helper"
require Rails.root.join("db/migrate/20261229010000_keep_open_packs_and_level_bar")

class KeepOpenPacksAndLevelBarTest < ActiveSupport::TestCase
  let(:migration) { KeepOpenPacksAndLevelBar.new }

  def player(name, **attributes) = User.create!(email: "#{name}@example.com", password: "duelista123", nickname: name, age_group: "18+", **attributes)

  def pack(name, rule, sources: [])
    @code = @code.to_i + 1
    card = Card.create!(name: "Carta #{@code}", engine_code: @code, card_type: "Spell", source_revision: 1)
    Pack.create!(name:, position: @code, price: 100, cards_per_pack: 5, availability: rule, sources:).tap { |pack| pack.pack_cards.create!(card:, rarity: "common") }
  end

  it "o pacote que já abriu continua aberto quando a regra muda; o que só abre hoje, não" do
    by_level = pack("Nível", { regra: "nivel", nivel: 27 })
    from_other = pack("Vizinho", { regra: "nivel", nivel: 40 }, sources: [ "Nível" ])
    pack("Hoje", { regra: "dia", dia: Shop::Availability::DAYS[Time.current.wday], nivel_libera: 60 })
    veteran, beginner = player("Veterano", level: 30), player("Novato")
    2.times { migration.keep_open_packs }

    assert_equal [ [ by_level.id, from_other.id ], [] ], [ veteran, beginner ].map { |user| user.reload.kept_pack_ids.sort }
    Pack.update_all(availability: { regra: "nivel", nivel: 90 })
    assert_equal [ true, false ], [ veteran, beginner ].map { |user| Shop::Availability.for(user).of(by_level.reload)[:available] }
  end

  it "a barra do nível fica na mesma altura com o custo novo, e ninguém muda de nível" do
    half = player("Meio", level: 18, dp_earned: 21_300, level_started_dp: 20_700)
    top = player("Topo", level: 99, dp_earned: 350_000, level_started_dp: 73_209)
    fresh = player("Zero")
    migration.keep_level_bar

    assert_equal [ 21_300 - 1_400, 73_209, 0 ], [ half, top, fresh ].map { |user| user.reload.level_started_dp }
    assert_equal [ [], [], [] ], [ half, top, fresh ].map { |user| Economy::Level.climbed(user) }
    assert_equal [ 18, 99, 1 ], [ half, top, fresh ].map(&:level)
  end
end
