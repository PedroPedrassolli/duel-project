module PoolCards
  FILES = [ "cartas.yml", *GameData::Pool::NEW_CARDS ].freeze

  def self.pool = @pool ||= FILES.flat_map { |file| YAML.safe_load_file(CharacterCards::SEEDS.join(file)) }.index_by { |card| card["nome"] }

  def self.row(card)
    CharacterCards.row(card).merge(property: card["propriedade"], card_attribute: card["atributo"], race: card["raca"], scale: card["escala"],
                                   text: card["texto"], pendulum_text: card["texto_pendulo"], era: card.fetch("era", "gx"))
  end

  def self.code(name) = CharacterCards.row(pool.fetch(name))[:engine_code]

  def add_cards(names)
    missing = names - Card.where(name: names).pluck(:name)
    Card.insert_all!(missing.map { |name| PoolCards.row(PoolCards.pool.fetch(name)) }) if missing.any?
  end

  def own(user, cards)
    add_cards(cards.keys)
    ids = Card.where(name: cards.keys).pluck(:name, :id).to_h
    user.collection_cards.insert_all!(cards.map { |name, quantity| { card_id: ids.fetch(name), quantity:, obtained_at: Time.current } })
  end
end
