module DmEra
  ID = "dm"
  JOINED = "gx"

  module_function

  def access = GameSettings.all.dig("dm_era", "access")

  def open? = open_to?(nil)

  def for_admins? = access == "admins"

  def open_to?(user) = NewEras.open_to?(user) && (access == "everyone" || (for_admins? && user.present? && user.admin?))

  def keep_unlocks
    Characters::Unlocks.keep(Characters::Roster.all(dm: false).map(&:id), Characters::Roster.all) unless access == "off"
  end

  def shown(era, open) = era == ID && !open ? JOINED : era

  def stored(era, open) = era == JOINED && !open ? [ ID, JOINED ] : [ era ]

  def eras(open) = open ? Card::ERAS : Card::ERAS - [ ID ]
end
