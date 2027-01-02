module OpenVrains
  def open_vrains = Current.game_settings = GameSettings::DEFAULTS.merge("vrains" => { "access" => "everyone" })
end
