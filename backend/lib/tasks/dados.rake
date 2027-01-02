namespace :dados do
  desc "Baixa da Yugipedia os dados do jogo de referência para db/seeds/jogo (uns 3 minutos)"
  task jogo: :environment do
    export = GameData::Export.new(GameData::Yugipedia.new)
    directory = Rails.root.join("db/seeds/jogo")
    FileUtils.mkdir_p(directory)
    export.files.each { |name, content| File.write(directory.join(name), content) }
    puts export.checks
  end

  desc "Monta o novas_eras.yml com as cartas do yaml-yugi (a pasta data/cards de um clone dele)"
  task :novas_eras, [ :pasta ] => :environment do |_task, arguments|
    directory = Rails.root.join("db/seeds/jogo")
    cards = GameData::NewEras.new(source: GameData::NewEras.read(arguments.fetch(:pasta)), pool: YAML.safe_load_file(directory.join("cartas.yml")),
                                  engine_types: GameData::Coverage.engine_database.reject { |row| row[:unofficial] }.to_h { |row| row.values_at(:id, :type) })
    File.write(directory.join("novas_eras.yml"), cards.file("novas_eras.yml"))
    puts cards.summary
  end

  desc "Monta o vrains.yml com as cartas do yaml-yugi (a pasta data/cards de um clone dele)"
  task :vrains, [ :pasta ] => :environment do |_task, arguments|
    directory = Rails.root.join("db/seeds/jogo")
    pool = %w[cartas.yml novas_eras.yml].flat_map { |file| YAML.safe_load_file(directory.join(file)) }
    cards = GameData::NewEras.new(source: GameData::NewEras.read(arguments.fetch(:pasta)), pool:,
                                  engine_types: GameData::Coverage.engine_database.reject { |row| row[:unofficial] }.to_h { |row| row.values_at(:id, :type) })
    File.write(directory.join("vrains.yml"), cards.file("vrains.yml"))
    puts cards.summary
  end

  desc "Monta o novos_pacotes.yml com as cartas do novas_eras.yml e os temas do temas_dos_pacotes.yml (a pasta data/cards do yaml-yugi)"
  task :novos_pacotes, [ :pasta ] => :environment do |_task, arguments|
    directory = Rails.root.join("db/seeds/jogo")
    packs = GameData::NewPacks.new(source: GameData::NewEras.read(arguments.fetch(:pasta)),
                                   cards: GameData::Pool.new_cards(directory), themes: YAML.safe_load_file(directory.join("temas_dos_pacotes.yml")))
    File.write(directory.join("novos_pacotes.yml"), packs.file)
    puts packs.summary
  end

  desc "Refaz a lista das cartas da era DM, pelo número delas na Konami (passe a pasta data/cards do yaml-yugi)"
  task :cartas_do_dm, [ :pasta ] => :environment do |_task, arguments|
    directory = Rails.root.join("db/seeds/jogo")
    pool = YAML.safe_load_file(directory.join("cartas.yml")) + GameData::Pool.new_cards(directory).select { |card| card["era"] == "gx" }
    cards = GameData::DmCards.new(source: GameData::NewEras.read(arguments.fetch(:pasta)), pool:)
    File.write(directory.join("cartas_do_dm.yml"), cards.file)
    puts cards.summary
  end

  desc "Cruza o pool com os scripts e o BabelCDB da engine, as imagens do YGOPRODeck e as errata da Yugipedia"
  task cobertura: :environment do
    cards = YAML.safe_load_file(Rails.root.join("db/seeds/jogo/cartas.yml"))
    coverage = GameData::Coverage.new(cards:, database: GameData::Coverage.engine_database,
                                      scripts: GameData::Coverage.engine_scripts, images: GameData::Coverage.ygoprodeck_images)
    client = GameData::Yugipedia.new
    game = client.pages_by_id([ GameData::Export::GAME ]).fetch(GameData::Export::GAME)
    coverage.era_texts = GameData::EraText.new(client, GameData::Wikitext.release_date(game.text))
                                          .texts(coverage.pre_errata_names)
    File.write(Rails.root.join("db/seeds/jogo/cobertura.yml"), coverage.file)
    puts coverage.summary
  end

  desc "Refaz a lista dos decks prontos da Konami, de onde a montagem automática aprende (passe a pasta data/cards do yaml-yugi)"
  task :decks_prontos, [ :pasta ] => :environment do |_task, arguments|
    seeds = Rails.root.join("db/seeds/jogo")
    names = [ "cartas.yml", *GameData::Pool::NEW_CARDS ].flat_map { |file| YAML.safe_load_file(seeds.join(file)).pluck("nome") }
    decks = GameData::OfficialDecks.new(source: GameData::NewEras.read(arguments.fetch(:pasta)), names:)
    File.write(seeds.join("decks_prontos_vrains.yml"), decks.file)
    puts decks.summary
  end

  desc "Mostra as frases de efeito e as fichas das cartas do jogo que ainda não têm português"
  task portugues: :environment do
    portuguese = GameData::Portuguese.new(Card.pluck(:engine_code))
    portuguese.missing_phrases.each { |phrase| puts "#{Duel::Portuguese.key(phrase)}: #{phrase}" }
    portuguese.missing_tokens.each { |code| puts "ficha #{code}: #{Duel::Engine.cards.texts(code).first}" }
  end
end
