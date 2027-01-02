class Banlist < ApplicationRecord
  DEFAULT = "Padrão do jogo".freeze
  VRAINS = "Padrão do VRAINS".freeze

  has_many :entries, class_name: "BanlistEntry", dependent: :destroy

  scope :in_force, ->(vrains) { where(name: vrains ? VRAINS : DEFAULT) }
end
