require "test_helper"

describe Duel::CardSummary do
  it "resume a ficha como o catálogo: só Token, com nome e texto em português, atributo, tipo, números, texto e imagem" do
    summary = Duel::CardSummary.call(46173680)

    _(summary.except(:text, :text_pt)).must_equal({ code: 46173680, name: "Doomsday Token", name_pt: "Ficha de Juízo Final", text_pt_unofficial: true, card_type: "Monster", attribute: "DARK",
                                          race: "Fiend", monster_types: [ "Token" ], level: 1, atk: 0, def: 0, image: 46173680 })
    _(summary[:text]).must_match(/Fires of Doomsday/)
    _(summary[:text_pt]).must_match(/"Fogos do Juízo Final"/)
  end

  it "escreve os tipos do monstro na ordem do catálogo e deixa o ? sem número" do
    synchro = Duel::CardSummary.call(50091196)
    _(synchro.values_at(:monster_types, :race, :attribute)).must_equal [ [ "Synchro", "Tuner", "Effect" ], "Machine", "LIGHT" ]
    _(Duel::CardSummary.call(10000).values_at(:atk, :def)).must_equal [ nil, nil ]
  end

  it "mostra no monstro Link o número e as setas, sem Nível nem DEF, e o Tipo Ciberso" do
    decode_talker = Duel::CardSummary.call(1861629)

    _(decode_talker.slice(:race, :monster_types, :link, :arrows, :atk)).must_equal({ race: "Cyberse", monster_types: %w[Link Effect], link: 3, arrows: 0x1 | 0x4 | 0x80, atk: 2300 })
    _(decode_talker.keys & %i[level def]).must_be_empty
  end

  it "dá a propriedade da magia e da armadilha" do
    _(Duel::CardSummary.call(46173679)[:property]).must_equal "Quick-Play"
    _(Duel::CardSummary.call(4931121).values_at(:card_type, :property)).must_equal [ "Trap", "Normal" ]
  end

  it "não dá imagem para a carta do anime e devolve nil para o código que não existe" do
    _(Duel::CardSummary.call(511000005)).wont_include :image
    _(Duel::CardSummary.call(1)).must_be_nil
  end

  it "dá à ficha do anime a imagem montada só para ela, com o próprio texto" do
    images = [ 100000082, 52768391 ].map { |code| Duel::CardSummary.call(code)[:image] }

    _(images).must_equal [ "https://img.yugipedia.com/c/c0/LordofDarknessToken-MADU-EN-VG-artwork.png", "LordofDarknessToken-MADU-EN-VG-artwork.png" ].map { |source| GameData::Pictures.code(source) }
    _(images.uniq.size).must_equal 2
  end

  it "dá à cópia da ficha com outro desenho o nome em português da ficha, e a própria imagem" do
    _(Duel::CardSummary.call(73915053).values_at(:name_pt, :image)).must_equal [ "Ficha de Ovelha", 73915053 ]
  end

  it "mostra na ficha pequena ou sem imagem a carta escolhida no fichas.yml, e nas cópias dela também" do
    sheep = [ 67284108, 67284109, 67284110, 67284111 ].map { |code| Duel::CardSummary.call(code)[:image] }
    mecha = [ 31533705, 22110648, 904186 ].map { |code| Duel::CardSummary.call(code)[:image] }

    _(sheep.uniq).must_equal [ 67284108 ]
    _(mecha.uniq).must_equal [ GameData::Pictures.code("MechaPhantomBeastToken-DULI-EN-VG.png") ]
    _(Duel::CardSummary.call(42427231)[:image]).must_equal GameData::Pictures.code("MachineToken-MADU-EN-VG-artwork.png")
  end
end
