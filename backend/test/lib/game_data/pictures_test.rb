require "test_helper"

describe GameData::Pictures do
  it "a imagem do YGOPRODeck sai pelo código, e a da Yugipedia, pelo nome do arquivo" do
    _(GameData::Pictures.url(16226786)).must_equal "https://images.ygoprodeck.com/images/cards/16226786.jpg"
    _(GameData::Pictures.url("NightAssailant-AST-NA-SP-UE.png")).must_equal "https://img.yugipedia.com/2/2f/NightAssailant-AST-NA-SP-UE.png"
  end

  it "a imagem publicada em outro site sai pelo endereço da página, que também dá o número dela" do
    page = "https://www.deviantart.com/alanmac95/art/Arcana-Force-VIII-The-Strength-743623555"

    _(GameData::Pictures.url(page)).must_equal page
    _(GameData::Pictures.code(page)).must_equal 400_000_000 + (Zlib.crc32(page) % 100_000_000)
  end

  it "a carta do anime ganha um número novo, porque o navegador guarda a imagem antiga por um ano" do
    _(GameData::Pictures.code(100000105)).must_equal 300000105
    _(GameData::Pictures.code(6089145)).must_equal 6089145
  end

  it "o número da impressão da Yugipedia sai do nome do arquivo, então trocar a impressão troca o número" do
    first = GameData::Pictures.code("NightAssailant-AST-NA-SP-UE.png")

    _(first).must_equal 488_584_436
    _(GameData::Pictures.code("NightAssailant-RP01-EN-C-UE.png")).wont_equal first
  end
end
