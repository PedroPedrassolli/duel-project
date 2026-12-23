namespace :e2e do
  desc "Banco de teste para o duelo de ponta a ponta (GXP-57): o catálogo com todas as épocas, quatro jogadores com o deck inicial e um deck do Arc-V para o Syrus"
  task preparar: :environment do
    abort "Só no banco de teste (RAILS_ENV=test)." unless Rails.env.test?

    Catalog::Importer.new.run
    GameSetting.find_or_initialize_by(key: "new_eras").update!(value: GameSettings::DEFAULTS["new_eras"].merge("access" => "everyone"))
    %w[Jaden Syrus Bastion Chazz].each do |name|
      user = User.find_or_initialize_by(email: "#{name.downcase}@example.com")
      next if user.persisted?

      user.update!(password: "duelista123", nickname: name, age_group: "18+", terms_accepted_at: Time.current,
                   email_verified_at: Time.current)
      Decks::StarterDeck.give_to(user)
    end

    syrus = User.find_by!(email: "syrus@example.com")
    unless syrus.decks.exists?(name: "Deck do Arc-V")
      card = Card.find_by!(name: "Performapal Hip Hippo")
      rows = syrus.decks.first.deck_cards.order(:id).map { |row| row.slice(:card_id, :section, :quantity, :destiny) }
      rows.first["card_id"] = card.id
      syrus.collection_cards.create!(card:, quantity: 3, obtained_at: Time.current)
      syrus.decks.create!(name: "Deck do Arc-V").deck_cards.create!(rows)
    end
    puts "Pronto: jaden@example.com, syrus@example.com, bastion@example.com e chazz@example.com, senha duelista123."
  end
end
