require "test_helper"

describe Characters::Roster do
  let(:roster) { everyone.select { |character| character.era == "gx" } }
  let(:everyone) { Characters::Roster.all(dm: false) }

  it "tem os 30 personagens na ordem, de alunos a lendas, com o Yugi por último" do
    _(roster.map(&:id)).must_equal %w[chumley syrus hassleberry blair alexis chazz bastion atticus
                                      titan abidos zaloog camula tania kagemaru adrian viper yubel axel sartorius bonaparte banner
                                      zane crowler jesse aster jaden dark_magician_girl joey kaiba yugi]
    _(roster.map(&:position)).must_equal (1..30).to_a
    _(roster.chunk_while { |one, other| one.group == other.group }.map { |group| group.first.group.id })
      .must_equal %w[alunos sombras rivais professores chefes lendas]
    _(roster.map(&:group).uniq.map(&:short)).must_equal %w[Alunos Cavaleiros Rivais Professores Chefes Lendas]
    _(roster.map(&:skill)).must_equal [ 1 ] * 8 + [ 2 ] * 18 + [ 3 ] * 4
  end

  it "do GX, ensaiam o turno os professores, os chefes e as lendas, que são o fim da trilha; das outras eras, todos menos a Luna" do
    _(roster.select(&:rehearses)).must_equal roster.last(11)
    _((everyone - roster).reject(&:rehearses).map(&:id)).must_equal %w[luna]
  end

  it "nas outras eras, o Trudge, a Luna e o Gong, do começo das trilhas, jogam no nível mais fácil, e a Luna nem ensaia" do
    easiest = (everyone - roster).select { |character| character.skill == 1 }

    _(easiest.to_h { |character| [ character.id, character.rehearses ] }).must_equal({ "trudge" => true, "luna" => false, "gong" => true })
    _((everyone - roster - easiest).select { |character| character.skill != character.group.skill || !character.rehearses }).must_be_empty
  end

  it "tem uma trilha para cada era nova, escondida, cada uma com o próprio começo e fim" do
    trails = everyone.group_by(&:era).transform_values { |list| list.map(&:id) }

    _(trails.transform_values(&:size)).must_equal({ "gx" => 30, "5ds" => 10, "zexal" => 10, "arcv" => 12 })
    _(trails.values.drop(1).map { |ids| ids.values_at(0, -1) }).must_equal [ %w[trudge yusei], %w[bronk astral], %w[gong leo_akaba] ]
    _(everyone.map(&:id).uniq.size).must_equal 62
    _(everyone.select(&:upcoming)).must_equal everyone - roster
    trudge, yusei = %w[trudge yusei].map { |id| Characters::Roster.find(id) }
    _([ Characters::Roster.before(trudge), Characters::Roster.after(yusei), Characters::Roster.after(trudge).id ]).must_equal [ nil, nil, "luna" ]
  end

  it "o prêmio das eras novas sobe a cada personagem, dentro da faixa da era" do
    ranges = { "5ds" => [ 700, 1700 ], "zexal" => [ 850, 2000 ], "arcv" => [ 1000, 2400 ] }
    ranges.each do |era, range|
      prizes = Characters::Roster.trail(era).map(&:victory_bonus)

      _(prizes.minmax).must_equal range
      _(prizes).must_equal prizes.uniq.sort
    end
  end

  it "acha pelo id e diz quem vem depois" do
    chumley = Characters::Roster.find("chumley")

    _(chumley.name).must_equal "Chumley"
    _(chumley.group.name).must_equal "Alunos da Academia"
    _(Characters::Roster.after(chumley).id).must_equal "syrus"
    _(Characters::Roster.after(Characters::Roster.find("yugi"))).must_be_nil
    _(Characters::Roster.find("pegasus")).must_be_nil
  end

  it "paga posição vezes um multiplicador que começa em 40 e sobe 1 a cada personagem" do
    _(Characters::Roster.find("chumley").victory_bonus).must_equal 40
    _(Characters::Roster.find("syrus").victory_bonus).must_equal 82
    _(Characters::Roster.find("kagemaru").victory_bonus).must_equal 742
    _(Characters::Roster.find("zane").victory_bonus).must_equal 1342
    _(Characters::Roster.find("yugi").victory_bonus).must_equal 2070
    _(roster.map(&:victory_bonus).each_cons(2).map { |before, after| after - before }).must_equal (0...29).map { |index| 42 + (2 * index) }
  end

  describe "os decks" do
    let(:everyone) { Characters::Roster.all }

    def self.pool
      @pool ||= begin
        seeds = Rails.root.join("db/seeds/jogo")
        exceptions = GameData::Pool.exceptions(seeds)
        old = YAML.safe_load_file(seeds.join("cartas.yml")).to_h { |card| [ card["nome"], card.merge("codigo" => GameData::Pool.engine_code(card, exceptions)) ] }
        GameData::Pool.new_cards(seeds).to_h { |card| [ card["nome"], card.merge("codigo" => card["passcode"]) ] }.merge(old)
      end
    end

    let(:pool) { self.class.pool }
    let(:extra_types) { %w[Fusion Synchro Xyz] }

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
      everyone.each do |character|
        deck = character.deck

        _(deck.card_names).must_include character.signature
        deck.swaps.each do |swap|
          _(pool.dig(swap["sai"], "fonte")).must_be_nil "#{character.id}: #{swap['sai']} está no pool, não precisa de troca"
          _(deck.main.fetch(swap["entra"])).must_be :>=, swap["quantidade"]
        end
      end
      _(everyone.select { |character| character.era == "gx" && character.deck.swaps.any? }.map(&:id)).must_equal %w[dark_magician_girl kaiba yugi]
    end

    it "guardam o nome, o nível e a fonte de cada deck; os das eras novas são montados à mão" do
      everyone.each do |character|
        _(character.deck.name).must_be :present?
        _(1..10).must_include character.deck.level
        _(character.deck.source.is_a?(Integer)).must_equal character.era == "gx"
        _(character.description).must_be :present?
      end
    end
  end
end
