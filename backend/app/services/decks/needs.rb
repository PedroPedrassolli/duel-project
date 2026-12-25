module Decks
  module Needs
    SEEN = 8
    DECK = AutoBuild::SIZE
    IN_DECK = 3.0
    CHANCES = (0..DECK).map { |copies| 1 - (0...SEEN).reduce(1.0) { |none, draw| none * (DECK - copies - draw).clamp(0, DECK) / (DECK - draw) } }.freeze
    LOSS = { "Monster" => 1, "Spell" => 4, "Trap" => 4 }.freeze

    module_function

    def of(traits)
      { company: traits.quoted.any?, kind: traits.kinds.any? { |kind| !traits.kind?(kind) }, targets: traits.picky? }.select { |_need, asked| asked }.keys
    end

    def answers?(need, traits, other)
      case need
      when :company then traits.mentions?(other) || traits.families.intersect?(other.families)
      when :kind then traits.kinds.any? { |kind| other.kind?(kind) }
      else traits.wants?(other)
      end
    end

    def missing(traits, copies)
      chance = traits.from_deck ? [ copies / IN_DECK, 1 ].min : CHANCES[copies.clamp(0, DECK)]
      LOSS.fetch(traits.kind) * (1 - chance)
    end
  end
end
