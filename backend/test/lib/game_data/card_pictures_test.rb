require "test_helper"

describe GameData::CardPictures do
  let(:cards) do
    [ { code: 1, name: "Ulevo", source: 10, kind: "yugipedia" }, { code: 2, name: "Zero Sprite", source: 20, kind: "yugipedia" },
      { code: 3, name: "Arcana", source: 30, kind: "yugipedia" }, { code: 4, name: "Sem Nada", source: 40, kind: "yugipedia" },
      { code: 5, name: "Clear Wall", source: 50, kind: "tela" },
      { code: 6, name: "Ring of Destruction", source: 60, kind: "epoca", errata: 600, text: "Destroy 1 face-up monster." },
      { code: 7, name: "Sem Galeria", source: 70, kind: "epoca", errata: 700, text: "Old text." } ]
  end
  let(:errata) do
    <<~WIKI
      == English ==
      {{Errata table
      | lore1 = Destroy 1 monster.
      | cap1  = [[IOC-SE3]]<br />[[Invasion of Chaos: Special Edition]]
      | lore2 = Destroy 1 face-up monster.
      | cap2  = [[CP02-EN008]]<br />[[Champion Pack: Game Two]]
      | lore3 = Target 1 face-up monster.
      | cap3  = [[BP01-EN050]]<br />[[Battle Pack: Epic Dawn]]
      }}
    WIKI
  end
  let(:client) do
    page = GameData::Yugipedia::Page.new(id: 1, revision: 600, title: "Card Errata:Ring of Destruction", text: errata)
    Object.new.tap do |fake|
      fake.define_singleton_method(:images_by_title) do |titles|
        { "Ulevo" => "https://img/Ulevo-WCS-EN-UR-UE.png", "Zero Sprite" => "https://img/ZeroSprite-JP-EN-VG-info.png",
          "Arcana" => "https://img/Arcana-TFGX-JP-OP.png", "Clear Wall" => "https://img/ClearWall-SDCW-EN-C-1E.png" }.slice(*titles)
      end
      fake.define_singleton_method(:images_by_revision) do |_revisions|
        { 20 => "https://img/ZeroSprite-EN-VG-info.png", 30 => "https://img/Arcana-EN-VG-info.png",
          50 => "https://img/ClearWall-GX06-EN-VG-info.png" }
      end
      fake.define_singleton_method(:pages_by_revision) { |_revisions| { 600 => page } }
      fake.define_singleton_method(:gallery_files) do |name|
        name == "Ring of Destruction" ? [ "File:RingofDestruction-BP01-EN-R-1E.png", "File:RingofDestruction-CP02-AE-R.png",
                                          "File:RingofDestruction-CP02-JP-R.png", "File:RingofDestruction-CP02-EN-R-UE.png" ] : []
      end
      fake.define_singleton_method(:file_urls) do |files|
        files.reject { |file| file.include?("-AE-") }.to_h { |file| [ file, "https://img/#{file.delete_prefix('File:')}" ] }
      end
    end
  end

  it "prefere a impressão em inglês; senão, recorta a carta da tela do jogo; sem imagem, fica de fora" do
    _(GameData::CardPictures.new(client).lines(cards).first(3)).must_equal [
      "1\thttps://img/Ulevo-WCS-EN-UR-UE.png",
      "2\thttps://img/ZeroSprite-EN-VG-info.png\t5 4 108 154",
      "3\thttps://img/Arcana-EN-VG-info.png\t5 4 108 154"
    ]
  end

  it "usa a tela do jogo na carta do anime, mesmo com uma impressão de mesmo nome e outro texto" do
    _(GameData::CardPictures.new(client).lines(cards)).must_include "5\thttps://img/ClearWall-GX06-EN-VG-info.png\t5 4 108 154"
  end

  it "usa na carta pré-errata a impressão em inglês do set da versão do texto que já tem arquivo; sem ela, fica de fora" do
    lines = GameData::CardPictures.new(client).lines(cards)

    _(lines).must_include "6\thttps://img/RingofDestruction-CP02-EN-R-UE.png"
    _(lines.map { |line| line.split("\t").first }).wont_include "7"
  end
end
