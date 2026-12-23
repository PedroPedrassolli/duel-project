require "test_helper"

class Duel::LastingEffectsTest < ActiveSupport::TestCase
  RAPID_WARRIOR = 255_998
  STYGIAN_DIRGE = 81_489_939
  VORSE_RAIDER = 14_898_066
  UTOPIA = 84_013_237
  MZONE = Duel::Query::MONSTERS
  SZONE = Duel::Query::SPELLS
  UP = DuelPuzzle::FACE_UP_ATTACK

  before { Duel::Engine.any_instance.expects(:record_error).never }

  def notes(duel) = Duel::Events.from(duel.messages).select { |event| event[:type] == "note" }

  def view(duel, hints: []) = Duel::View.new(duel, 0).to_h(turn: 1, turn_team: 0, phase: 0x04, prompt: nil, prompt_team: 0, hints:)

  it "a restrição do turno aparece no jogador, em português, e sai na Fase Final" do
    duel = DuelPuzzle.new([ [ 1, RAPID_WARRIOR, MZONE, 0, UP ] ]).start
    duel.choose(duel.next_prompt, command: "end")
    duel.choose(duel.next_prompt, command: "activate", index: 0)
    idle = duel.next_prompt
    note = notes(duel).sole
    assert_equal [ 1, nil, true ], note.values_at(:controller, :location, :added)
    assert_equal [ nil, [ %(Sob o efeito de "Guerreiro Rápido") ] ], view(duel, hints: [ note.merge(kind: "note") ])[:sides].pluck(:notes)

    duel.choose(idle, command: "end")
    duel.next_prompt
    assert_equal [ note.merge(added: false) ], notes(duel)
  end

  it "o nível mudado por efeito aparece só no monstro que mudou" do
    duel = DuelPuzzle.new([ [ 0, VORSE_RAIDER, MZONE, 0, UP ], [ 0, VORSE_RAIDER, MZONE, 1, DuelPuzzle::FACE_DOWN_DEFENSE ], [ 0, UTOPIA, MZONE, 2, UP ],
                              [ 0, STYGIAN_DIRGE, SZONE, 0, UP ], [ 1, VORSE_RAIDER, MZONE, 0, UP ] ]).start
    duel.next_prompt
    mine, theirs = view(duel)[:sides].map { |side| side[:monsters].compact.map { |card| card.values_at(:code, :level) } }

    assert_equal [ [ VORSE_RAIDER, nil ], [ VORSE_RAIDER, nil ], [ UTOPIA, nil ] ], mine
    assert_equal [ [ VORSE_RAIDER, 3 ] ], theirs
  end

  it "o que está em vigor numa carta aparece nela, em português e uma vez só, e não nas outras" do
    duel = DuelPuzzle.new([ [ 0, VORSE_RAIDER, MZONE, 0, UP ], [ 0, VORSE_RAIDER, MZONE, 1, UP ] ]).start
    duel.next_prompt
    hint = { kind: "note", controller: 0, location: MZONE, sequence: 0, value: 3206 }

    assert_equal [ [ "Não pode atacar" ], nil ], view(duel, hints: [ hint, hint ])[:sides].first[:monsters].first(2).pluck(:notes)
  end

  it "toda frase do motor que uma carta mostra em vigor tem português" do
    folder = Rails.root.join("vendor/engine/CardScripts")
    codes = GameData::Pool.codes(Rails.root.join("db/seeds/jogo"))
    paths = GameData::Auxiliary.paths(folder)
    used = codes.filter_map { |code| paths[code] }.flat_map { |path| File.binread(path).scan(/SetDescription\((3\d{3})\)/).flatten.map(&:to_i) }.uniq

    assert_operator used.size, :>, 30
    assert_empty used - Duel::LastingEffects::TEXTS.keys
  end
end
