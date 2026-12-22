module NewEras
  ACCESS = %w[off admins everyone].freeze

  module_function

  def access = GameSettings.all.dig("new_eras", "access")

  def bonus_percent = GameSettings.all.dig("new_eras", "bonus_percent") || GameSettings::DEFAULTS.dig("new_eras", "bonus_percent")

  def open? = access == "everyone"

  def brand = open? ? "Duel Project" : "GX Project"

  def for_admins? = access == "admins"

  def open_to?(user) = open? || (for_admins? && user.present? && user.admin?)
end
