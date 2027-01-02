require "test_helper"

describe Characters::Roster do
  let(:roster) { Characters::Roster.trail("gx") }
  let(:everyone) { Characters::Roster.all }
  let(:old) { everyone.select { |character| %w[dm gx].include?(character.era) } }

  it "tem os 26 personagens do GX na ordem, de alunos a chefes, e as quatro lendas no fim da trilha do DM" do
    _(roster.map(&:id)).must_equal %w[chumley syrus hassleberry blair alexis chazz bastion atticus
                                      titan abidos zaloog camula tania kagemaru adrian viper yubel axel sartorius bonaparte banner
                                      zane crowler jesse aster jaden]
    _(roster.map(&:position)).must_equal (1..26).to_a
    _(roster.chunk_while { |one, other| one.group == other.group }.map { |group| group.first.group.id }).must_equal %w[alunos sombras rivais professores chefes]
    _(roster.map(&:group).uniq.map(&:short)).must_equal %w[Alunos Cavaleiros Rivais Professores Chefes]
    _(roster.map(&:skill)).must_equal [ 1 ] * 8 + [ 2 ] * 13 + [ 3 ] * 5

    legends = Characters::Roster.trail("dm").last(4)
    _(legends.map(&:id)).must_equal %w[dark_magician_girl joey kaiba yugi]
    _(legends.map { |character| [ character.group.short, character.skill, character.victory_bonus ] }).must_equal [ 2000, 2090, 2180, 2270 ].map { |prize| [ "Lendas", 3, prize ] }
  end

  it "o fim da trilha de toda época joga no nível mais forte" do
    _(Card::ERAS.index_with { |era| Characters::Roster.trail(era).last.skill }).must_equal(Card::ERAS.index_with { 3 })
  end

  it "todos ensaiam o turno, menos os rivais do DM antes dos finalistas e três do VRAINS, duros demais quando ensaiam" do
    _(everyone.reject(&:rehearses).map { |character| character.era == "dm" ? character.group.id : character.id }.uniq).must_equal %w[amigos reino castelo cidade blue_angel specter varis]
  end

  it "nas épocas novas, o Trudge, a Luna, o Gong e os três primeiros do VRAINS jogam no nível mais fácil" do
    easiest = (everyone - old).select { |character| character.skill == 1 }

    _(easiest.map(&:id)).must_equal %w[trudge luna gong hanoi akira_zaizen brave_battler]
    _((everyone - old - easiest).reject { |character| character.skill == character.group.skill }.map(&:id)).must_equal %w[ai blue_maiden soulburner]
  end

  it "tem uma trilha para cada época, cada uma com o próprio começo e fim" do
    trails = everyone.group_by(&:era).transform_values { |list| list.map(&:id) }

    _(trails.transform_values(&:size)).must_equal({ "dm" => 24, "gx" => 26, "5ds" => 10, "zexal" => 10, "arcv" => 12, "vrains" => 12 })
    _(trails.values.map { |ids| ids.values_at(0, -1) }).must_equal [ %w[tea yugi], %w[chumley jaden], %w[trudge yusei], %w[bronk astral], %w[gong leo_akaba], %w[hanoi playmaker] ]
    _(everyone.map(&:id).uniq.size).must_equal 94
    trudge, yusei = %w[trudge yusei].map { |id| Characters::Roster.find(id) }
    _([ Characters::Roster.before(trudge), Characters::Roster.after(yusei), Characters::Roster.after(trudge).id ]).must_equal [ nil, nil, "luna" ]
  end

  it "o prêmio sobe a cada personagem, e a época mais antiga começa e termina pagando um pouco menos" do
    prizes = Card::ERAS.index_with { |era| Characters::Roster.trail(era).map(&:victory_bonus) }

    _(prizes.transform_values(&:minmax)).must_equal({ "dm" => [ 200, 2270 ], "gx" => [ 450, 2325 ], "5ds" => [ 750, 2370 ], "zexal" => [ 850, 2380 ], "arcv" => [ 1025, 2400 ], "vrains" => [ 1150, 2415 ] })
    _(prizes.values).must_equal prizes.values.map { |trail| trail.uniq.sort }
  end

  it "nenhum personagem paga menos do que pagava antes da análise de 28/12/2026" do
    before = { "dm" => [ *(1..20).map { |position| position * (39 + position) }, 1782, 1876, 1972, 2070 ],
               "gx" => (1..26).map { |position| position * (39 + position) },
               "5ds" => [ 700, 800, 900, 1050, 1150, 1250, 1350, 1500, 1600, 1700 ],
               "zexal" => [ 850, 1000, 1100, 1250, 1350, 1500, 1600, 1750, 1850, 2000 ],
               "arcv" => [ 1000, 1150, 1250, 1400, 1500, 1650, 1750, 1900, 2000, 2150, 2250, 2400 ] }
    drops = before.flat_map { |era, prizes| Characters::Roster.trail(era).zip(prizes).select { |character, prize| character.victory_bonus < prize } }

    _(drops).must_be_empty
  end

  it "acha pelo id e diz quem vem depois" do
    chumley = Characters::Roster.find("chumley")

    _(chumley.name).must_equal "Chumley"
    _(chumley.group.name).must_equal "Alunos da Academia"
    _(Characters::Roster.after(chumley).id).must_equal "syrus"
    _(Characters::Roster.after(Characters::Roster.find("yugi"))).must_be_nil
    _(Characters::Roster.find("ninguem")).must_be_nil
  end

  it "cada degrau da mesma trilha vale o mesmo DP" do
    steps = everyone.group_by(&:era).transform_values { |trail| trail.map(&:victory_bonus).each_cons(2).map { |before, after| after - before }.uniq }

    _(steps).must_equal({ "dm" => [ 90 ], "gx" => [ 75 ], "5ds" => [ 180 ], "zexal" => [ 170 ], "arcv" => [ 125 ], "vrains" => [ 115 ] })
  end

  describe "os decks" do
    def self.pool
      @pool ||= begin
        seeds = Rails.root.join("db/seeds/jogo")
        exceptions = GameData::Pool.exceptions(seeds)
        old = YAML.safe_load_file(seeds.join("cartas.yml")).to_h { |card| [ card["nome"], card.merge("codigo" => GameData::Pool.engine_code(card, exceptions)) ] }
        GameData::Pool.new_cards(seeds).to_h { |card| [ card["nome"], card.merge("codigo" => card["passcode"]) ] }.merge(old)
      end
    end

    let(:pool) { self.class.pool }
    let(:extra_types) { %w[Fusion Synchro Xyz Link] }

    it "têm só cartas do pool, com código na engine" do
      everyone.each do |character|
        missing = character.deck.card_names.reject { |name| pool[name]&.fetch("codigo") }

        _(missing).must_be_empty "#{character.id}: fora do pool"
      end
    end

    it "têm o tamanho e as cópias que a regra deixa, cada carta no deck certo" do
      everyone.each do |character|
        deck = character.deck
        copies = deck.main.merge(deck.extra) { |_name, main, extra| main + extra }

        _(40..60).must_include deck.main.values.sum
        _(deck.extra.values.sum).must_be :<=, 15
        _(copies.select { |_name, count| count > 3 }).must_be_empty "#{character.id}: mais de 3 cópias"
        _(deck.main.keys.select { |name| pool[name]["tipos"].to_a.intersect?(extra_types) }).must_be_empty "#{character.id}: Extra no Main"
        _(deck.extra.keys.reject { |name| pool[name]["tipos"].to_a.intersect?(extra_types) }).must_be_empty "#{character.id}: Main no Extra"
      end
    end

    it "têm a carta-símbolo e as cartas que entraram nas trocas" do
      (everyone - Characters::Roster.trail("dm").first(20)).each do |character|
        deck = character.deck

        _(deck.card_names).must_include character.signature
        deck.swaps.each do |swap|
          _(pool.dig(swap["sai"], "fonte")).must_be_nil "#{character.id}: #{swap['sai']} está no pool, não precisa de troca"
          _(deck.main.fetch(swap["entra"])).must_be :>=, swap["quantidade"]
        end
      end
      _((roster + Characters::Roster.trail("dm").last(4)).select { |character| character.deck.swaps.any? }.map(&:id)).must_equal %w[dark_magician_girl kaiba yugi]
    end

    it "guardam o nome, o nível e a fonte de cada deck; os das eras novas são montados à mão" do
      everyone.each do |character|
        _(character.deck.name).must_be :present?
        _(1..10).must_include character.deck.level
        _(character.deck.source.is_a?(Integer)).must_equal old.include?(character)
        _(character.description).must_be :present?
      end
    end
  end
end
