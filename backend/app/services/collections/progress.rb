module Collections
  class Progress
    def initialize(user)
      @owned_ids = user.collection_cards.select(:card_id)
      @cards = Card.shown_to(user)
      @packs = Pack.shown_to(user)
    end

    def total = counts(owned: @cards.where(id: @owned_ids).count, cards: @cards.count)

    def packs
      cards = PackCard.group(:pack_id).count
      owned = PackCard.where(card_id: @owned_ids).group(:pack_id).count
      @packs.order(:position).ids.map { |id| { id:, **counts(owned: owned.fetch(id, 0), cards: cards.fetch(id, 0)) } }
    end

    private

    def counts(owned:, cards:)
      { owned:, cards:, percent: cards.zero? ? 0.0 : (owned * 100.0 / cards).round(1) }
    end
  end
end
