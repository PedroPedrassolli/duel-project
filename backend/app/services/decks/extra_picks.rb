module Decks
  class ExtraPicks
    MIN_XYZ_MATERIALS = 4
    OTHER_EXTRA = /(?:Synchro|Fusion|Xyz) (?:Monster|Tuner)/i

    def initialize(main)
      @main = main
      @monsters = main.select { |traits, _copies| traits.monster? && !traits.extra? }
    end

    def possible?(target)
      return @main.any? { |traits, _copies| traits.name == target.summoned_by } if target.summoned_by
      return false if target.materials.match?(OTHER_EXTRA) || !materials_in_deck?(target)

      if target.type?("Fusion") then !target.needs_fusion_spell? || @main.any? { |traits, _copies| traits.fusion_spell? && traits.fuses?(target) }
      elsif target.type?("Synchro") then synchro?(target)
      else xyz?(target)
      end
    end

    def materials_in_deck?(target) = Materials.new(target).in?(@monsters.keys)

    private

    def synchro?(target)
      materials = Materials.new(target)
      tuners = @monsters.keys.select { |traits| materials.tuner?(traits) }.map { |traits| traits.card.level }
      others = @monsters.keys.select { |traits| materials.other?(traits) }.map { |traits| traits.card.level }.uniq
      others += others.combination(2).map(&:sum)
      tuners.any? { |tuner| others.include?(target.card.level - tuner) }
    end

    def xyz?(target)
      materials = Materials.new(target)
      @monsters.sum { |traits, copies| traits.card.level == target.card.level && materials.accepts?(traits) ? copies : 0 } >= MIN_XYZ_MATERIALS
    end
  end
end
