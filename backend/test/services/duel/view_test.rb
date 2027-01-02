require "test_helper"

class Duel::ViewTest < ActiveSupport::TestCase
  let(:recording) { Duel::HealthCheck.recording }
  let(:engine) { Duel::Engine.new(seed: recording[:seed], decks: recording[:decks]).start.tap(&:advance) }
  let(:state) { { turn: 1, turn_team: 0, phase: 0x04, prompt_team: 0 } }

  after { engine.close }

  it "mostra a própria mão e esconde a do outro; o deck é só a quantidade" do
    mine, theirs = Duel::View.new(engine, 0).to_h(**state, prompt: nil)[:sides]

    assert(mine[:hand].all? { |card| recording[:decks][0][:main].include?(card[:code]) })
    assert_equal [ { hidden: true } ] * theirs[:hand].size, theirs[:hand]
    assert_equal [ 8000, [ nil ] * 5, [ nil ] * 5 ], mine.values_at(:lp, :monsters, :spells)
    assert_equal recording[:decks][1][:main].size - theirs[:hand].size, theirs[:deck]
    assert_not theirs.key?(:extra_cards)
  end

  it "a pergunta só vai para quem responde, sem o código das cartas escondidas do outro" do
    prompt = { type: :select_card, player: 0, min: 1, max: 1,
               cards: [ { code: 11, controller: 1, location: Duel::Query::HAND, sequence: 0 },
                        { code: 22, controller: 1, location: Duel::Query::MONSTERS, sequence: 0, position: 0x8 },
                        { code: 33, controller: 1, location: Duel::Query::MONSTERS, sequence: 1, position: 0x1 },
                        { code: 44, controller: 0, location: Duel::Query::HAND, sequence: 0 } ] }

    view = Duel::View.new(engine, 0).to_h(**state, prompt:)
    assert_equal [ 0, 0, 33, 44 ], view[:prompt][:cards].pluck(:code)
    assert_equal [ "main1", 0 ], view.values_at(:phase, :waiting_for)
    assert_not Duel::View.new(engine, 1).to_h(**state, prompt:).key?(:prompt)
  end

  it "no campo, a carta virada do outro só mostra a posição; as próprias aparecem inteiras" do
    cards = {
      [ 0, Duel::Query::MONSTERS ] => [ { code: 5, position: 0x8, atk: 1000, def: 900 } ],
      [ 1, Duel::Query::MONSTERS ] => [ nil, { code: 6, position: 0x8, atk: 1200, def: 1100 }, { code: 7, position: 0x1, atk: 800, def: 600 } ],
      [ 1, Duel::Query::GRAVE ] => [ { code: 8, position: 0x1 } ],
      [ 1, Duel::Query::BANISHED ] => [ { code: 9, position: 0x1, public: true }, { code: 10, position: 0xA, public: false } ],
      [ 0, Duel::Query::SPELLS ] => [ { code: 15, position: 0xA }, { code: 16, position: 0x5 } ],
      [ 0, Duel::Query::HAND ] => [ { code: 11, public: true }, { code: 12, public: false } ],
      [ 1, Duel::Query::HAND ] => [ { code: 13, public: true }, { code: 14, public: false } ]
    }
    fake = Object.new
    fake.define_singleton_method(:deck_reversed) { false }
    fake.define_singleton_method(:pendulum?) { false }
    fake.define_singleton_method(:links?) { false }
    fake.define_singleton_method(:monster_zones) { 5 }
    fake.define_singleton_method(:query_field) { [ { lp: 8000, deck: 30, extra: 0 }, { lp: 7000, deck: 31, extra: 0 } ] }
    fake.define_singleton_method(:query_location) { |team, location| cards.fetch([ team, location ], []) }
    mine, theirs = Duel::View.new(fake, 0).sides

    assert_equal({ face_down: true, defense: true, code: 5, atk: 1000, def: 900 }, mine[:monsters].first)
    assert_equal [ nil, { face_down: true, defense: true }, { face_down: false, defense: false, code: 7, atk: 800, def: 600 } ], theirs[:monsters]
    assert_equal [ [ { code: 8 } ], [ { code: 9 }, { hidden: true } ] ], theirs.values_at(:grave, :banished)
    assert_equal [ [ true, false ], [ false, false ] ], mine[:spells].first(2).map { |card| card.values_at(:face_down, :defense) }
    assert_equal [ { code: 11, public: true }, { code: 12 } ], mine[:hand]
    assert_equal [ { code: 13 }, { hidden: true } ], theirs[:hand]
  end

  it "o valor declarado aparece na carta do campo, menos na carta virada do outro (GXP-236)" do
    cards = {
      [ 0, Duel::Query::SPELLS ] => [ { code: 17_078_030, position: 0x5 } ],
      [ 1, Duel::Query::MONSTERS ] => [ { code: 6, position: 0x8, atk: 0, def: 0 }, { code: 7, position: 0x1, atk: 800, def: 600 } ]
    }
    fake = Object.new
    fake.define_singleton_method(:deck_reversed) { false }
    fake.define_singleton_method(:pendulum?) { false }
    fake.define_singleton_method(:links?) { false }
    fake.define_singleton_method(:monster_zones) { 5 }
    fake.define_singleton_method(:query_field) { [ { lp: 8000, deck: 30, extra: 0 }, { lp: 8000, deck: 30, extra: 0 } ] }
    fake.define_singleton_method(:query_location) { |team, location| cards.fetch([ team, location ], []) }
    hints = [ { controller: 0, location: 8, sequence: 0, kind: "number", value: 3000 },
              { controller: 1, location: 4, sequence: 0, kind: "turn", value: 2 },
              { controller: 1, location: 4, sequence: 1, kind: "turn", value: 1 } ]

    mine, theirs = Duel::View.new(fake, 0).to_h(**state, prompt: nil, hints:)[:sides]
    assert_equal({ kind: "number", value: 3000 }, mine[:spells].first[:hint])
    assert_equal [ nil, { kind: "turn", value: 1 } ], theirs[:monsters].first(2).map { |card| card[:hint] }
  end

  it "a contagem de turnos leva o total da carta quando ele é fixo (GXP-321)" do
    cards = { [ 0, Duel::Query::SPELLS ] => [ { code: 72_302_403, position: 0x5 }, { code: 17_078_030, position: 0x5 } ] }
    fake = Object.new
    fake.define_singleton_method(:deck_reversed) { false }
    fake.define_singleton_method(:pendulum?) { false }
    fake.define_singleton_method(:links?) { false }
    fake.define_singleton_method(:monster_zones) { 5 }
    fake.define_singleton_method(:query_field) { [ { lp: 8000, deck: 30, extra: 0 }, { lp: 8000, deck: 30, extra: 0 } ] }
    fake.define_singleton_method(:query_location) { |team, location| cards.fetch([ team, location ], []) }
    hints = [ { controller: 0, location: 8, sequence: 0, kind: "turn", value: 1 },
              { controller: 0, location: 8, sequence: 1, kind: "turn", value: 2 } ]

    mine = Duel::View.new(fake, 0).to_h(**state, prompt: nil, hints:)[:sides].first
    assert_equal [ { kind: "turn", value: 1, limit: 3 }, { kind: "turn", value: 2 } ], mine[:spells].first(2).map { |card| card[:hint] }
  end

  it "mostra ATK original quando mudou, marcadores, dono, carta negada e a ligação do equipamento" do
    cards = {
      [ 0, Duel::Query::MONSTERS ] => [ nil, { code: 35_809_262, position: 0x1, atk: 3100, def: 1200, base_atk: 2100, base_def: 1200, owner: 0 },
                                        { code: 44_729_197, position: 0x1, atk: 1800, def: 1800, base_atk: 1800, base_def: 1800, owner: 1 },
                                        { code: 71_413_901, position: 0x1, atk: 1900, def: 1000, base_atk: 1600, base_def: 1000, owner: 0, counters: 1 } ],
      [ 0, Duel::Query::SPELLS ] => [ nil, nil, { code: 40_619_825, position: 0x1, owner: 0, equip: { controller: 0, location: Duel::Query::MONSTERS, sequence: 1 } },
                                      { code: 97_077_563, position: 0x1, owner: 0, targets: [ { controller: 1, location: Duel::Query::MONSTERS, sequence: 0 } ] } ],
      [ 1, Duel::Query::MONSTERS ] => [ { code: 6, position: 0x1, atk: 800, def: 600, base_atk: 800, base_def: 600, owner: 1, disabled: true },
                                        { code: 7, position: 0x8, atk: 900, def: 900, base_atk: 1000, owner: 1, counters: 2, disabled: true } ]
    }
    fake = Object.new
    fake.define_singleton_method(:deck_reversed) { false }
    fake.define_singleton_method(:pendulum?) { false }
    fake.define_singleton_method(:links?) { false }
    fake.define_singleton_method(:monster_zones) { 5 }
    fake.define_singleton_method(:query_field) { [ { lp: 8000, deck: 30, extra: 0 }, { lp: 8000, deck: 30, extra: 0 } ] }
    fake.define_singleton_method(:query_location) { |team, location| cards.fetch([ team, location ], []) }

    mine, theirs = Duel::View.new(fake, 0).sides

    wing, steam, breaker = mine[:monsters].values_at(1, 2, 3)
    assert_equal [ 3100, 2100 ], wing.values_at(:atk, :base_atk)
    assert_not wing.key?(:base_def)
    assert_equal 1, steam[:owner]
    assert_not wing.key?(:owner)
    assert_equal [ 1, 1600 ], breaker.values_at(:counters, :base_atk)
    assert_equal [ { team: 0, zone: "monsters", sequence: 1 } ], mine[:spells][2][:links]
    assert_equal [ { team: 1, zone: "monsters", sequence: 0 } ], mine[:spells][3][:links]
    assert_not mine[:spells][2].key?(:base_atk)
    assert theirs[:monsters][0][:disabled]
    assert_equal({ face_down: true, defense: true }, theirs[:monsters][1])
  end

  it "a pergunta traz o texto de cada descrição (efeitos e opções da carta e o Saque do Destino)" do
    painful = 74191942 << 20
    view = ->(prompt) { Duel::View.new(engine, 0).to_h(**state, prompt:)[:prompt] }

    options = view.call({ type: :select_option, player: 0, options: [ painful, painful | 1 ] })
    assert_equal [ "Escolher 5 cartas do seu Deck", "Escolher 1 carta para adicionar à mão do seu oponente" ], options[:options_text]
    assert_equal "Usar o Saque do Destino?", view.call({ type: :select_yesno, player: 0, description: Duel::Engine::DESTINY_DRAW_QUESTION })[:text]
    chain = view.call({ type: :select_chain, player: 0, chains: [ { code: 74191942, controller: 0, location: 2, sequence: 0, description: painful | 1 } ] })
    assert_equal "Escolher 1 carta para adicionar à mão do seu oponente", chain[:chains].first[:text]
    assert_nil view.call({ type: :select_yesno, player: 0, description: 30 })[:text]
  end

  it "esconde também as cartas obrigatórias da soma; o número anunciado não vira texto" do
    hidden = { code: 11, controller: 1, location: Duel::Query::HAND, sequence: 0, sum: 4 }
    view = ->(prompt) { Duel::View.new(engine, 0).to_h(**state, prompt:)[:prompt] }

    assert_equal [ 0 ], view.call({ type: :select_sum, player: 0, must: [ hidden ], cards: [] })[:must].pluck(:code)
    assert_not view.call({ type: :announce_number, player: 0, options: [ 1 << 20 ] }).key?(:options_text)
  end

  it "a dica do que escolher traz o texto quando é de uma carta" do
    view = ->(hint) { Duel::View.new(engine, 0).to_h(**state, prompt: { type: :select_card, player: 0, hint:, cards: [] })[:prompt] }

    assert_equal "Escolher 1 carta para adicionar à mão do seu oponente", view.call((74191942 << 20) | 1)[:hint_text]
    assert_nil view.call(502)[:hint_text]
  end

  it "os eventos chegam com o que cada lado vê e a corrente com o texto de cada efeito" do
    painful = 74191942 << 20
    events = [ { type: "draw", team: 0, codes: [ 11 ] } ]
    chain = [ { code: 74191942, controller: 0, location: 8, sequence: 0, position: 1, description: painful | 1, link: 1 } ]
    view = ->(viewer) { Duel::View.new(engine, viewer).to_h(**state, prompt: nil, events:, chain:) }

    assert_equal [ { type: "draw", team: 0, count: 1 } ], view.call(1)[:events]
    assert_equal events, view.call(0)[:events]
    assert_equal "Escolher 1 carta para adicionar à mão do seu oponente", view.call(1)[:chain].first[:text]
  end

  it "todas as etapas da batalha aparecem como battle" do
    assert_equal %w[battle battle end], [ 0x08, 0x40, 0x200 ].map { |phase| Duel::View.new(engine, 0).to_h(**state, phase:, prompt: nil)[:phase] }
  end

  it "manda junto o resumo das cartas à vista que o catálogo não tem, como as fichas" do
    Card.create!(engine_code: 46986414, name: "Dark Magician", source_revision: 1)
    Catalog::Snapshot.reset!
    monsters = [ { code: 46986414, position: 0x1, atk: 2500, def: 2100 }, { code: 46173680, position: 0x8, atk: 0, def: 0 } ]
    fake = Object.new
    fake.define_singleton_method(:deck_reversed) { false }
    fake.define_singleton_method(:pendulum?) { false }
    fake.define_singleton_method(:links?) { false }
    fake.define_singleton_method(:monster_zones) { 5 }
    fake.define_singleton_method(:query_field) { [ { lp: 8000, deck: 30, extra: 0 }, { lp: 8000, deck: 30, extra: 0 } ] }
    fake.define_singleton_method(:query_location) { |team, location| team.zero? && location == Duel::Query::MONSTERS ? monsters : [] }
    events = [ { type: "draw", team: 0, codes: [ 33900648 ] }, { type: "set", controller: 1, code: 0, location: 0x4, sequence: 0 } ]
    view = Duel::View.new(fake, 0).to_h(**state, prompt: nil, events:)

    _(view[:cards].keys).must_equal [ 46173680, 33900648 ]
    _(view[:cards][46173680]).must_equal Duel::CardSummary.call(46173680)
    _(Duel::View.new(fake, 1).to_h(**state, prompt: nil, events: [])).wont_include :cards
    Catalog::Snapshot.reset!
  end
  it "as cartas do Extra na escolha levam os materiais, em português quando houver (GXP-323)" do
    Card.create!(engine_code: 6_205_579, name: "Master of Oz", source_revision: 1,
                 text: "\"Big Koala\" + \"Des Kangaroo\"\nNo effect.", text_pt: "\"Grande Coala\" + \"Canguru Des\"")
    Card.create!(engine_code: 25_655_502, name: "Bickuribox", source_revision: 1, text: "\"Crass Clown\" + \"Dream Clown\"")
    Card.create!(engine_code: 46_986_414, name: "Dark Magician", source_revision: 1, text: "The ultimate wizard.")
    prompt = { type: :select_card, player: 0, min: 1, max: 1,
               cards: [ { code: 6_205_579, controller: 0, location: Duel::Query::EXTRA, sequence: 0 },
                        { code: 25_655_502, controller: 0, location: Duel::Query::EXTRA, sequence: 1 },
                        { code: 46_986_414, controller: 0, location: Duel::Query::EXTRA, sequence: 2 },
                        { code: 99, controller: 0, location: Duel::Query::EXTRA, sequence: 3 },
                        { code: 46_986_414, controller: 0, location: Duel::Query::HAND, sequence: 0 } ] }

    cards = Duel::View.new(engine, 0).to_h(**state, prompt:)[:prompt][:cards]
    assert_equal [ "\"Grande Coala\" + \"Canguru Des\"", "\"Crass Clown\" + \"Dream Clown\"", nil, nil, nil ], cards.map { |card| card[:materials] }
  end

  it "diz as zonas travadas de cada lado, sem virar aviso da carta (GXP-469)" do
    hints = [ { controller: 1, location: 4, sequence: 0, kind: "locked" }, { controller: 1, location: 8, sequence: 3, kind: "locked" } ]
    mine, theirs = Duel::View.new(engine, 0).to_h(**state, prompt: nil, hints:)[:sides]

    assert_not mine.key?(:locked)
    assert_equal [ [ 4, 0 ], [ 8, 3 ] ], theirs[:locked]
  end
end
