class Pack < ApplicationRecord
  PORTUGUESE = YAML.safe_load_file(Rails.root.join("db/seeds/jogo/nomes_dos_pacotes.yml")).freeze

  include ShownByEra

  has_many :pack_cards, dependent: :destroy
  has_many :cards, through: :pack_cards

  scope :on_sale, -> { where(id: PackCard.select(:pack_id)) }

  def self.title(name) = PORTUGUESE.fetch(name, name)
  def title = self.class.title(name)

  def self.rules(availability) = availability["regra"] == "qualquer" ? availability["regras"] : [ availability ]

  def self.sources = where("sources <> '[]'").order(:position).pluck(:name, :sources).to_h

  def self.opened_by(goal)
    on_sale.order(:position, :id).select { |pack| rules(pack.availability).any? { |rule| rule >= goal } }.map(&:title)
  end
end
