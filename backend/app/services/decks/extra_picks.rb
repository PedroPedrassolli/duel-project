module Decks
  class ExtraPicks
    MIN_XYZ_MATERIALS = 4
    OTHER_EXTRA = /(?:Synchro|Fusion|Xyz) (?:Monster|Tuner)/i

    def initialize(main)
      @main = main
      @monsters = main.select { |traits, _copies| traits.monster? }
    end

    def possible?(target)
      return false if target.materials.match?(OTHER_EXTRA) || !materials_in_deck?(target)

      if target.type?("Fusion") then !target.needs_fusion_spell? || @main.any? { |traits, _copies| traits.fusion_spell? }
      elsif target.type?("Synchro") then synchro?(target.card.level)
      else xyz?(target)
      end
    end

    private

    def materials_in_deck?(target)
      names = target.materials.scan(Traits::QUOTED).flatten
      kinds = target.materials.gsub(Traits::QUOTED, "")
      names.all? { |name| @monsters.any? { |traits, _copies| traits.name.include?(name) } } &&
        kinds.scan(Traits::RACE).all? { |race| @monsters.any? { |traits, _copies| traits.card.race == race } } &&
        kinds.scan(Traits::ATTRIBUTE).all? { |attribute| @monsters.any? { |traits, _copies| traits.card.card_attribute == attribute } }
    end

    def synchro?(level)
      tuners, others = @monsters.partition { |traits, _copies| traits.type?("Tuner") }.map { |rows| rows.map { |traits, _copies| traits.card.level }.uniq }
      others += others.combination(2).map(&:sum)
      tuners.any? { |tuner| others.include?(level - tuner) }
    end

    def xyz?(target)
      races = target.materials.scan(Traits::RACE)
      fitting = @monsters.select { |traits, _copies| traits.card.level == target.card.level && (races.empty? || races.include?(traits.card.race)) }
      fitting.sum(&:last) >= MIN_XYZ_MATERIALS
    end
  end
end
