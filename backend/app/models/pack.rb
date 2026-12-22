class Pack < ApplicationRecord
  include Upcoming

  has_many :pack_cards, dependent: :destroy
  has_many :cards, through: :pack_cards
end
