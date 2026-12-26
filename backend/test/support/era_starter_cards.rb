module EraStarterCards
  def load_era_starter_cards(starters = Decks::EraStarter.all) = add_cards(starters.flat_map { |starter| starter.main.keys + starter.extra.keys }.uniq)

  def open_dm_era(access = "everyone")
    %w[new_eras dm_era].each { |key| GameSetting.find_or_initialize_by(key:).update!(value: { "access" => access }) }
    Current.reset
  end
end
