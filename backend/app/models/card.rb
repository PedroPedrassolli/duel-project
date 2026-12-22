class Card < ApplicationRecord
  include Upcoming

  has_many :pack_cards, dependent: :destroy
  has_many :packs, through: :pack_cards
  has_many :banlist_entries, dependent: :destroy
  has_many :converter_group_cards, dependent: :destroy

  def summary = { id:, name:, name_pt:, image: image_code }.compact
end
