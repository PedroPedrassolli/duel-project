require "test_helper"

describe GameData::NewEras do
  def data(number, name, password: number * 10, **rest)
    { "konami_id" => number, "password" => password, "name" => { "en" => name, "pt" => "#{name} pt" }, "text" => { "en" => "Text.", "pt" => "Texto." },
      "card_type" => "Spell", "property" => "Normal", "yugipedia_page_id" => number + 1 }.merge(rest.stringify_keys)
  end

  let(:odd_eyes) do
    data(11_213, "Odd-Eyes", card_type: "Monster", property: nil, monster_type_line: "Dragon / Pendulum / Effect", attribute: "DARK", level: 7,
                             atk: 2500, def: 2000, pendulum_scale: 4, pendulum_effect: { "en" => "Scale text.", "pt" => "Texto da escala." })
  end
  let(:utopia) do
    data(9_575, "Utopia", card_type: "Monster", property: nil, monster_type_line: "Warrior / Xyz / Effect", attribute: "LIGHT", rank: 4, atk: "?", def: 2000)
  end
  let(:talker) do
    data(13_000, "Talker", card_type: "Monster", property: nil, monster_type_line: "Cyberse / Link / Effect", attribute: "DARK", link_arrows: %w[↙ ⬆ ↘], atk: 2300)
  end
  let(:source) do
    [ odd_eyes, utopia, data(7_935, "Last GX"), data(7_936, "First 5D's"), data(11_210, "First Arc-V"), data(13_033, "Last Arc-V"), data(13_034, "First VRAINS"), data(15_144, "Last VRAINS"), data(15_145, "After VRAINS"),
      data(9_000, "Early Scale", card_type: "Monster", monster_type_line: "Dragon / Pendulum"), data(12_999, "RAM", monster_type_line: "Cyberse / Effect"), talker,
      data(100, "Same Code"), data(101, "Printed Later"), data(102, "TRAP hole", password: 5), data(103, "Not In Engine", password: 6), data(nil.to_i, "No Number", konami_id: nil) ]
  end
  let(:pool) { [ { "nome" => "Old Name", "passcode" => 1000 }, { "nome" => "Anime", "passcode_oficial" => 1010 }, { "nome" => "Trap Hole" } ] }
  let(:engine_types) { source.to_h { |card| [ card["password"], 0x2 ] }.except(6).merge(112_130 => 0x1000021, 130_000 => 0x4000021, 95_750 => 0x801021, 90_000 => 0x1000011) }
  let(:new_eras) { GameData::NewEras.new(source:, pool:, engine_types:) }

  it "separa as eras pelo número da carta, com todo Pêndulo no Arc-V e todo Ciberso e Link no VRAINS, sem repetir o pool nem passar do VRAINS" do
    _(new_eras.cards.map { |card| card.values_at(:era, :nome) }).must_equal [
      [ "gx", "Last GX" ], [ "5ds", "First 5D's" ], [ "zexal", "Utopia" ],
      [ "arcv", "Early Scale" ], [ "arcv", "First Arc-V" ], [ "arcv", "Last Arc-V" ], [ "arcv", "Odd-Eyes" ],
      [ "vrains", "First VRAINS" ], [ "vrains", "Last VRAINS" ], [ "vrains", "RAM" ], [ "vrains", "Talker" ]
    ]
    _(new_eras.summary).must_equal({ cartas: 11, gx: 1, "5ds": 1, zexal: 1, arcv: 4, vrains: 4, sem_texto_pt: 0 })
  end

  it "guarda a escala e os dois textos do Pêndulo, a classe do Xyz no nível, os tipos da engine e nada no ATK \"?\"" do
    _(new_eras.card(odd_eyes)).must_equal(
      { nome: "Odd-Eyes", era: "arcv", passcode: 112_130, tipo: "Monster", atributo: "DARK", raca: "Dragon", tipos: %w[Pendulum Effect], nivel: 7, escala: 4,
        atk: 2500, def: 2000, texto: "Text.", texto_pendulo: "Scale text.", nome_pt: "Odd-Eyes pt", texto_pt: "Texto.", texto_pendulo_pt: "Texto da escala.", pagina: 11_214 }
    )
    _(new_eras.card(utopia).slice(:tipos, :nivel, :atk, :def)).must_equal({ tipos: %w[Xyz Tuner Effect], nivel: 4, def: 2000 })
  end

  it "guarda no monstro Link o número e as setas, na ordem em que aparecem na carta, sem Nível nem DEF" do
    _(new_eras.card(talker).slice(:raca, :tipos, :nivel, :link, :setas, :atk, :def)).must_equal(
      { raca: "Cyberse", tipos: %w[Link Effect], link: 3, setas: %w[⬆ ↙ ↘], atk: 2300 }
    )
  end

  it "o arquivo gerado volta igual ao ser lido, e a pasta do yaml-yugi é lida carta por carta" do
    files = GameData::NewEras::FILES.keys.map { |name| YAML.safe_load(new_eras.file(name)) }

    _(files.map(&:size)).must_equal [ 7, 4 ]
    _(files.flatten(1)).must_equal new_eras.cards.map(&:stringify_keys)
    Dir.mktmpdir do |directory|
      File.write(File.join(directory, "1.json"), utopia.to_json)
      _(GameData::NewEras.read(directory)).must_equal [ utopia ]
    end
  end
end
