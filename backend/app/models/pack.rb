class Pack < ApplicationRecord
  include Upcoming

  PORTUGUESE = YAML.safe_load_file(Rails.root.join("db/seeds/jogo/nomes_dos_pacotes.yml")).freeze

  has_many :pack_cards, dependent: :destroy
  has_many :cards, through: :pack_cards

  def self.title(name) = PORTUGUESE.fetch(name, name)
  def title = self.class.title(name)
end
