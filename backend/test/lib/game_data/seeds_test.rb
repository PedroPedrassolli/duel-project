require "test_helper"

describe "dados do jogo de referência" do
  def load(name) = YAML.safe_load_file(Rails.root.join("db/seeds/jogo", name))

  let(:packs) { load("pacotes.yml") }
  let(:availability) { load("disponibilidade.yml") }
  let(:missions) { YAML.safe_load_file(Rails.root.join("db/seeds/missoes.yml")) }
  let(:codes) { YAML.safe_load_file(Rails.root.join("db/seeds/codigos.yml")) }
  let(:rules) { %w[sempre dia nivel porcentagem_de_pacote porcentagem_do_total codigo todos_os_desafios qualquer missao] }

  let(:rules_by_pack) { availability.merge(load("novos_pacotes.yml").to_h { |pack| pack.values_at("nome", "regra") }) }

  it "tem a regra de disponibilidade de cada pacote, e só deles" do
    _(availability.keys.sort).must_equal packs.pluck("nome").sort
  end

  it "separa o DM do GX pela época de verdade: 2.072 cartas e 34 pacotes são do DM" do
    dm = load("cartas_do_dm.yml").to_set
    old_packs = packs + load("novos_pacotes.yml").select { |pack| pack["era"] == "gx" }
    pool = (load("cartas.yml") + load("novas_eras.yml").select { |card| card["era"] == "gx" }).pluck("nome")

    _(dm.size).must_equal 2_072
    _(dm - pool).must_be_empty
    _([ "Dark Magician", "Blue-Eyes White Dragon", "Exodia the Forbidden One", "Slifer the Sky Dragon", "Dark Magician Girl", "Machina Force" ].reject { |name| dm.include?(name) }).must_be_empty
    _([ "Elemental HERO Avian", "Elemental HERO Neos", "Cyber Dragon", "Ancient Gear Golem", "Destiny HERO - Plasma" ].select { |name| dm.include?(name) }).must_be_empty
    _(old_packs.size).must_equal 50
  end

  it "usa só os tipos de regra conhecidos, e pacote citado existe" do
    all = availability.values.flat_map { |rule| [ rule, *rule["regras"] ] }

    _(all.pluck("regra").uniq - rules).must_be_empty
    _(all.filter_map { |rule| rule["pacote"] } - packs.pluck("nome")).must_be_empty
  end

  it "põe cada carta nova em um pacote só, com quatro raridades, preço da era e um jeito de abrir que existe" do
    shop = load("novos_pacotes.yml")
    characters = load("novos_personagens.yml")
    groups = characters["grupos"].to_h { |group| group.values_at("id", "era") }
    owners = characters["personagens"].to_h { |character| [ character["id"], groups.fetch(character["grupo"]) ] }
    rules = shop.group_by { |pack| pack.dig("regra", "regra") }

    _(shop.flat_map { |pack| pack["cartas"].pluck("passcode") }.sort).must_equal load("novas_eras.yml").pluck("passcode").sort
    _(shop.pluck("era").tally).must_equal({ "gx" => 2, "5ds" => 23, "zexal" => 23, "arcv" => 29 })
    _((shop + packs).pluck("nome").uniq.size).must_equal shop.size + packs.size
    _(shop.pluck("ordem").uniq.size).must_equal shop.size
    _(shop.reject { |pack| pack["cartas"].pluck("raridade").uniq.size == 4 && pack["cartas"].size.between?(40, 90) }).must_be_empty
    _(rules.keys.sort).must_equal %w[missao porcentagem_de_pacote sempre vitoria]
    _(rules["porcentagem_de_pacote"].map { |pack| pack.dig("regra", "pacote") } - shop.pluck("nome")).must_be_empty
    _(rules["vitoria"].reject { |pack| owners[pack.dig("regra", "personagem")] == pack["era"] }).must_be_empty
  end

  it "libera pela missão certa, e a missão cita pacotes e cartas que existem" do
    by_mission = rules_by_pack.select { |_pack, rule| rule["regra"] == "missao" }.group_by { |_pack, rule| rule["missao"] }
    names = load("cartas.yml").pluck("nome")
    prizes = missions.flat_map { |mission| mission.dig("premio", "carta_da_vez").to_a + mission.dig("premio", "carta_sorteada_entre").to_a }

    _(by_mission.keys - missions.pluck("id")).must_be_empty
    missions.select { |mission| mission["libera_pacotes"] }.each do |mission|
      _(mission["libera_pacotes"].sort).must_equal by_mission.fetch(mission["id"]).map(&:first).sort
    end
    _(prizes.size).must_equal 18
    _(prizes - names).must_be_empty
  end

  it "libera pelo código certo, que dá para digitar na loja, e o disco dá as cartas da leitura de UMD" do
    rules = availability.flat_map { |pack, rule| [ rule, *rule["regras"] ].map { |each| [ pack, each ] } }
    by_code = rules.select { |_pack, rule| rule["regra"] == "codigo" }.group_by { |_pack, rule| rule["codigo"] }
    typed = codes.map { |code| code["codigo"].split }
    umd = load("extras.yml")["umd"]

    _(by_code.keys.sort).must_equal codes.pluck("id").sort
    codes.each { |code| _(code["libera_pacotes"].sort).must_equal by_code.fetch(code["id"]).map(&:first).sort }
    _(typed.flatten.uniq - %w[↑ ↓ ← → × ○]).must_be_empty
    _(typed.map(&:size).max).must_be :<=, 16
    _(typed.uniq.size).must_equal codes.size
    _(codes.select { |code| code["disco"] }.to_h { |code| [ code["disco"], code.dig("premio", "cartas") ] }).must_equal umd.except("fonte")
    _(codes.flat_map { |code| code.dig("premio", "cartas").to_a } - load("cartas.yml").pluck("nome")).must_be_empty
  end

  it "tem o que o jogador vê de toda carta: tipo e texto; atributo, raça e nível do monstro" do
    cards = load("cartas.yml")
    monsters, others = cards.partition { |card| card["tipo"] == "Monster" }

    _(cards.pluck("tipo").uniq.sort).must_equal %w[Monster Spell Trap]
    _(cards.reject { |card| card["texto"].present? && card["fonte"].is_a?(Integer) }).must_be_empty
    _(monsters.reject { |card| card.values_at("atributo", "raca", "nivel").all?(&:present?) }).must_be_empty
    _(others.reject { |card| card["propriedade"].present? && card["atributo"].nil? }).must_be_empty
  end

  it "tem as cartas das novas eras inteiras: 4.921, sem repetir o jogo, com escala e página" do
    cards = load("novas_eras.yml")
    monsters, others = cards.partition { |card| card["tipo"] == "Monster" }
    pendulums = monsters.select { |card| card["tipos"].include?("Pendulum") }

    _(cards.pluck("era").tally).must_equal({ "gx" => 110, "5ds" => 1452, "zexal" => 1593, "arcv" => 1766 })
    _(cards.pluck("passcode").uniq.size).must_equal cards.size
    _(cards.pluck("nome").map(&:downcase) & load("cartas.yml").pluck("nome").map(&:downcase)).must_be_empty
    _(cards.reject { |card| card["texto"].present? && card["pagina"].is_a?(Integer) }).must_be_empty
    _(monsters.reject { |card| card.values_at("atributo", "raca", "nivel", "tipos").all?(&:present?) && (card["tipos"] & %w[Normal Effect Fusion Synchro Xyz Ritual]).any? }).must_be_empty
    _(others.reject { |card| %w[Spell Trap].include?(card["tipo"]) && card["propriedade"].present? }).must_be_empty
    _(pendulums.size).must_equal 205
    _(monsters.select { |card| card["escala"] }).must_equal pendulums
  end

  it "mostra na carta pré-errata uma impressão com o texto da época, e na do anime uma impressão ou a imagem de um código" do
    exceptions = load("cobertura.yml")["excecoes"]
    pre_errata = exceptions.select { |item| item["motivo"] == "pre_errata" }
    anime = exceptions.select { |item| item["motivo"] == "anime" }

    _(pre_errata.reject { |item| item["imagem"] == "epoca" && item["texto"].present? && item["fonte_texto"].is_a?(Integer) }).must_be_empty
    prints = load("impressoes.yml")

    _(pre_errata.pluck("nome") - prints.keys).must_be_empty
    _(prints.keys - pre_errata.pluck("nome") - anime.pluck("nome")).must_be_empty
    _(anime.reject { |item| item["imagem"].is_a?(Integer) }).must_be_empty
  end

  it "a carta montada por um artista é do anime, diz de quem é e onde foi publicada, e não tem outra impressão" do
    artists = load("artistas.yml")
    anime = load("cobertura.yml")["excecoes"].select { |item| item["motivo"] == "anime" }.pluck("nome")

    _(artists.pluck("nome").uniq.size).must_equal artists.size
    _(artists.pluck("nome") - anime).must_be_empty
    _(artists.pluck("nome") & load("impressoes.yml").keys).must_be_empty
    _(artists.reject { |card| card["autor"].present? && card["pagina"].start_with?("https://www.deviantart.com/#{card["autor"].downcase}/art/") }).must_be_empty
    _(artists.reject { |card| card["imagem"].start_with?("https://images-wixmp-") }).must_be_empty
    _(artists.pluck("autor").uniq - Rails.root.join("../frontend/src/legal/TermsPage.tsx").read.scan(/[\w-]+/)).must_be_empty
  end

  it "não mostra na pré-errata a reimpressão de 25 anos, que traz o efeito de hoje, menos na Recycle, que não mudou" do
    _(load("impressoes.yml").select { |_name, file| file.to_s.include?("25thAnniversary") }.keys).must_equal [ "Recycle" ]
  end

  it "mostra em HD, com o texto certo, as cartas que estavam pequenas ou diferentes do jogo" do
    pictures = GameData::Pool.pictures(Rails.root.join("db/seeds/jogo"))
    duel_links = %w[AlienInfiltrator CyberBlader DarknessApproaches EmissaryoftheAfterlife Metalmorph Ojamandala SplendidVenus WulfLightswornBeast ZeroSprite]
    sources = duel_links.map { |name| "#{name}-DULI-EN-VG.png" } + [ 79853073 ]

    _(sources.map { |source| [ GameData::Pictures.code(source), GameData::Pictures.url(source) ] } - pictures).must_be_empty
    _(load("artistas.yml").pluck("nome")).must_include "Lorelei, the Symphonic Arsenal"
  end

  it "não repete o número da imagem em cartas diferentes" do
    codes = GameData::Pool.pictures(Rails.root.join("db/seeds/jogo")).map(&:first)

    _(codes.tally.select { |_code, times| times > 1 }).must_be_empty
  end

  it "guarda a fonte e o preço de todo pacote" do
    _(packs.reject { |pack| pack["fonte"].is_a?(Integer) && pack["preco"].is_a?(Integer) }).must_be_empty
  end
end
