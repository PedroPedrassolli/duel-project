module Duel
  module ColumnCards
    IN_SCRIPT = /[.:](?:Get|Is)(?:All)?Column/
    BY_OWN_ZONE = [ 10_045_474, 14_839_621, 34_244_455, 47_810_543, 65_500_515 ].freeze

    BEFORE_VRAINS = [ 3_784_444, 39_188_549, 76_573_257, 99_788_587 ].freeze

    module_function

    def include?(code)
      return false if BEFORE_VRAINS.include?(code) && !VrainsEra.open?

      BY_OWN_ZONE.include?(code) || Engine.scripts.read("c#{code}.lua").to_s.match?(IN_SCRIPT)
    end
  end
end
