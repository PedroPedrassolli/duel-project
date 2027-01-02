module Duel
  module Materials
    module_function

    def for(code)
      card = Card.find_by(engine_code: code)
      return unless card

      line = (card.text_pt.presence || card.text).to_s.lines.first.to_s.strip
      line if line.include?("+") || card.monster_types.intersect?(%w[Xyz Link])
    end
  end
end
