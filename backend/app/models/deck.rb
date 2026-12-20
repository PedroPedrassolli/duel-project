class Deck < ApplicationRecord
  LIMIT_PER_USER = 50

  belongs_to :user
  has_many :deck_cards, dependent: :delete_all

  normalizes :name, with: ->(name) { PlainText.line(name) }

  validates :name, presence: true, length: { maximum: 40 }
  validate :sleeve_allowed

  def mark_used! = update_column(:last_used_at, Time.current)

  private

  def sleeve_allowed
    return if Decks::Sleeve::COLORS.include?(sleeve)

    character = Decks::Sleeve.character(sleeve)
    return if character && user && Characters::Progress.new(user).wins(character).positive?

    errors.add(:sleeve, "precisa ser uma das cores ou um personagem que você já venceu")
  end
end
