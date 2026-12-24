module Decks
  class Needs
    def initialize(deck)
      @deck = deck
    end

    def met?(traits)
      others = @deck.except(traits)
      company?(traits, others) && kind?(traits, others) && targets?(traits, others)
    end

    private

    def company?(traits, others) = traits.quoted.empty? || others.any? { |other, _copies| traits.mentions?(other) || traits.families.intersect?(other.families) }

    def kind?(traits, others)
      traits.kinds.empty? || traits.kinds.any? { |kind| traits.kind?(kind) || others.any? { |other, _copies| other.kind?(kind) } }
    end

    def targets?(traits, others) = !traits.picky? || others.sum { |other, copies| traits.wants?(other) ? copies : 0 } >= traits.enough
  end
end
