module VrainsEra
  ID = "vrains".freeze
  ACCESS = %w[off admins everyone].freeze

  module_function

  def access = GameSettings.all.dig("vrains", "access")

  def open? = access == "everyone"

  def for_admins? = access == "admins"

  def open_to?(user) = open? || (for_admins? && user.present? && user.admin?)

  def eras(user) = open_to?(user) ? Card::ERAS : Card::ERAS - [ ID ]

  def era_groups(user) = Card::ERA_GROUPS.select { |_id, eras| eras.all? { |era| eras(user).include?(era) } }
end
