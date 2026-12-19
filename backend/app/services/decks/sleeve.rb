module Decks
  module Sleeve
    COLORS = %w[original arcano vermelho amarelo azul verde prata].freeze
    CHARACTER = /\Apersonagem:([\w-]+)\z/

    module_function

    def character(sleeve)
      id = sleeve.to_s[CHARACTER, 1]
      id && Characters::Roster.find(id)
    end

    def for_character(id) = "personagem:#{id}"

    def json(sleeve)
      character = character(sleeve)
      image = character && Card.find_by(name: character.signature)&.image_code
      { sleeve: sleeve.presence || "original", sleeve_image: image }.compact
    end
  end
end
