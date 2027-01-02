require "test_helper"

class Duel::FieldSpellTest < ActiveSupport::TestCase
  HAND = Duel::Query::HAND
  MZONE = Duel::Query::MONSTERS
  SZONE = Duel::Query::SPELLS
  GRAVE = Duel::Query::GRAVE
  UP = DuelPuzzle::FACE_UP_ATTACK
  DOWN = DuelPuzzle::FACE_DOWN_DEFENSE
  SET = 0xa
  FIELD = 5
  ALWAYS = Matches::ChainRules::Seat.new(chain_mode: "always", self_chain: true, choose_order: false, bot: false)
  JOY = "Dream Mirror of Joy"
  TERROR = "Dream Mirror of Terror"
  STROMBERG = "Golden Castle of Stromberg"
  ZOMBIE_WORLD = "Zombie World"
  HYPNAGOGIA = "Dream Mirror Hypnagogia"
  READS_BOTH_FIELDS = {
    "Doomking Balerdroch" => [ ZOMBIE_WORLD ], "Glow-Up Bloom" => [ ZOMBIE_WORLD ], "Necroworld Banshee" => [ ZOMBIE_WORLD ], "Signal Warrior" => [ ZOMBIE_WORLD ],
    "Hexe Trude" => [ STROMBERG ], "Iron Hans" => [ STROMBERG ], "Iron Knight" => [ STROMBERG ], "Prinzessin" => [ STROMBERG ],
    "Ikelos, the Dream Mirror Mara" => [ JOY ], "Morpheus, the Dream Mirror Black Knight" => [ JOY ], "Phantasos, the Dream Mirror Foe" => [ JOY ],
    "Ikelos, the Dream Mirror Sprite" => [ TERROR ], "Morpheus, the Dream Mirror White Knight" => [ TERROR ], "Phantasos, the Dream Mirror Friend" => [ TERROR ],
    "Dream Mirror Oneiromancy" => [ JOY, TERROR ], "Dream Mirror Phantasms" => [ JOY, TERROR ], "Ojama Emperor" => [ "Ojama Country" ],
    "Malefic Paradox Gear" => [ "Malefic World" ], "Malefic Territory" => [ "Malefic World" ]
  }.freeze
  ONLY_WITH_FIELD = [ "Doomking Balerdroch", "Hexe Trude", "Ikelos, the Dream Mirror Mara", "Morpheus, the Dream Mirror Black Knight", "Phantasos, the Dream Mirror Foe",
                      "Ikelos, the Dream Mirror Sprite", "Morpheus, the Dream Mirror White Knight", "Phantasos, the Dream Mirror Friend",
                      "Dream Mirror Oneiromancy", "Dream Mirror Phantasms", "Ojama Emperor", "Malefic Paradox Gear" ].freeze
  DECK = [ *READS_BOTH_FIELDS.keys, JOY, TERROR, "Malefic Parallel Gear", "Malefic Blue-Eyes White Dragon", "Pumpkin Carriage", "Glass Slippers" ].freeze

  before { Duel::Engine.any_instance.expects(:record_error).never }

  def code(name) = GoalPuzzle.code(name)

  def decks = [ { main: DECK.map { |name| code(name) } + ([ DuelPuzzle::FILLER ] * 15), extra: [] }, { main: [ DuelPuzzle::FILLER ] * 40, extra: [] } ]

  def table(name, field, owner)
    mine = [ MZONE, HAND, GRAVE ].map { |place| [ 0, code(name), place, 0, place == HAND ? DOWN : UP ] } if monster?(name)
    mine ||= [ [ 0, code("Gemini Elf"), MZONE, 0, UP ], [ 0, code(name), SZONE, 1, SET ], [ 0, code(name), SZONE, 2, UP ] ]
    rival = [ "Pot of Greed", "Cyber Dragon" ].map { |card| [ 1, code(card), HAND, 0, DOWN ] }
    [ *mine, *rival, *([ [ owner, code(field), SZONE, FIELD, UP ] ] if owner) ]
  end

  def monster?(name) = Duel::Engine.cards.find(code(name)).type.anybits?(0x1)

  def seen_with(name, field, owner)
    puzzle = GamePuzzle.new(table(name, field, owner), decks:, seats: { 0 => ALWAYS, 1 => ALWAYS }).start
    seen = Set.new
    30.times do
      prompt = puzzle.next_prompt
      prompt.values_at(:chains, :activatable, :summonable, :spsummonable).compact.flatten.each { |card| seen << card.slice(:location, :description) if card[:code] == code(name) }
      monsters(puzzle).each { |card| seen << card.slice(:code, :atk) if card[:code] == code(name) || !monster?(name) }
      puzzle.choose(prompt, quiet(prompt))
    end
    seen
  end

  def monsters(puzzle) = [ 0, 1 ].flat_map { |team| puzzle.query_location(team, MZONE) }.compact

  def quiet(prompt)
    case prompt[:type]
    when :select_idlecmd then rival_play(prompt) || { command: "end" }
    when :select_battlecmd then { command: "end" }
    when :select_position then { position: UP }
    when :select_chain then { index: prompt[:forced] ? 0 : -1 }
    when :select_card then { indexes: (0...prompt[:min]).to_a }
    else { yes: false }
    end
  end

  def rival_play(prompt)
    return unless prompt[:player] == 1

    { activatable: [ "activate", "Pot of Greed" ], spsummonable: [ "spsummon", "Cyber Dragon" ] }.each do |list, (command, name)|
      index = prompt[list].pluck(:code).index(code(name))
      return { command:, index: } if index
    end
    nil
  end

  READS_BOTH_FIELDS.each do |name, fields|
    it "#{name}: o Campo do oponente vale igual ao seu" do
      without = seen_with(name, fields.first, nil)
      fields.each do |field|
        mine = seen_with(name, field, 0)
        assert_equal mine, seen_with(name, field, 1), field
        assert_not_equal without, mine, field if ONLY_WITH_FIELD.include?(name)
      end
    end
  end

  it "a lista tem toda carta do VRAINS que olha a Zona do Campo dos dois lados" do
    reads = PoolCards.pool.keys.select { |name| Duel::Engine.scripts.read("c#{code(name)}.lua").to_s.include?("LOCATION_FZONE,LOCATION_FZONE") }
    vrains = YAML.load_file(Rails.root.join("db/seeds/jogo/vrains.yml")).pluck("nome")

    assert_equal READS_BOTH_FIELDS.keys.sort, (reads & vrains).sort
  end

  [ 0, 1 ].each do |player|
    it "a Hypnagogia põe um Campo de cada lado, e na regra de um Campo só fica o que o jogador #{player} pôs no próprio lado" do
      decks_of = player.zero? ? decks : decks.reverse
      puzzle = GamePuzzle.new([ [ player, code(HYPNAGOGIA), SZONE, 0, SET ] ], decks: decks_of, seats: { 0 => ALWAYS, 1 => ALWAYS }).start
      asked = []
      until asked.size == 2
        prompt = puzzle.next_prompt
        asked << prompt[:cards].pluck(:code) if prompt[:type] == :select_card
        index = prompt[:chains]&.pluck(:code)&.index(code(HYPNAGOGIA))
        puzzle.choose(prompt, index ? { index: } : first_choice(prompt))
      end
      puzzle.next_prompt

      kept = [ 0, 1 ].map { |team| puzzle.query_location(team, SZONE)[FIELD]&.dig(:code) }
      assert_equal [ code(JOY), nil ], player.zero? ? kept : kept.reverse
      assert_includes puzzle.query_location(player, GRAVE).pluck(:code), code(TERROR)
    end
  end

  def first_choice(prompt)
    return { indexes: [ prompt[:cards].pluck(:code).index(code(JOY)) || 0 ] } if prompt[:type] == :select_card

    quiet(prompt)
  end
end
