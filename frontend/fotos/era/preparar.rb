admin = User.find_by!(email: "crowler@example.com")
GameSettings.update!("vrains", { "access" => "admins" }, admin:, reason: "Fotos", version: 0) unless VrainsEra.for_admins?
%w[390 1280].each do |width|
  novo = User.find_or_initialize_by(email: "novo#{width}@example.com")
  next if novo.persisted?
  novo.update!(password: "duelista123", nickname: "Novo#{width}", age_group: "18+", terms_accepted_at: Time.current, email_verified_at: Time.current, role: "admin")
  Decks::EraStarter.give_first(novo)
end
mestre = User.find_or_initialize_by(email: "mestre@example.com")
mestre.update!(password: "duelista123", nickname: "Mestre", age_group: "18+", terms_accepted_at: Time.current, email_verified_at: Time.current, role: "admin")
roster = Characters::Roster.shown_to(mestre)
vrains = roster.select { |character| character.era == "vrains" }
roster.each_with_index do |character, index|
  next if vrains.last(3).include?(character)
  CharacterWin.find_or_create_by!(user: mestre, character: character.id) { |win| win.wins = 1 + index % 6; win.updated_at = index.minutes.ago }
end
CharacterWin.where(user: mestre, character: vrains[8].id).update_all(updated_at: 1.minute.from_now)
DpTransaction.create!(user: mestre, reason: "admin", amount: 90_000, balance_after: 90_000, key: "fotos") unless mestre.dp_transactions.exists?(key: "fotos")
now = Time.current
rows = Card.pluck(:id, :era).filter_map do |id, era|
  next unless era == "vrains" ? id % 10 < 7 : id % 10 < 4
  { user_id: mestre.id, card_id: id, quantity: 1 + id % 3, obtained_at: now, seen_at: now, created_at: now, updated_at: now }
end
CollectionCard.insert_all(rows, unique_by: %i[user_id card_id])
Decks::EraStarter.all.each { |starter| starter.give_to(mestre) }
mestre.update!(avatar: "character:#{vrains.first.id}")
puts [mestre.character_wins.count, mestre.collection_cards.count, mestre.decks.pluck(:name), vrains.map(&:id)].inspect
