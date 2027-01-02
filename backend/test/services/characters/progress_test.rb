require "test_helper"

class Characters::ProgressTest < ActiveSupport::TestCase
  def player(nickname, beaten: [], kept: [])
    user = User.create!(email: "#{nickname.downcase}@example.com", password: "duelista123", nickname:, age_group: "18+")
    beaten.each { |character| user.character_wins.create!(character:, wins: 1) }
    kept.each { |character| user.character_unlocks.create!(character:) }
    user
  end

  def unlocked?(user, id) = Characters::Progress.new(user).unlocked?(Characters::Roster.find(id))

  it "vencer um personagem libera o próximo da trilha dele, e só ele" do
    syrus = player("Syrus", beaten: %w[chumley syrus])

    assert unlocked?(syrus, "hassleberry")
    assert_not unlocked?(syrus, "blair")
    assert_not unlocked?(syrus, "mokuba")
  end

  it "a liberação guardada vale mesmo sem vencer o anterior, e só para aquele personagem" do
    jaden = player("Jaden", beaten: %w[jaden], kept: %w[dark_magician_girl])

    assert unlocked?(jaden, "dark_magician_girl")
    assert_not unlocked?(jaden, "joey")
  end

  it "quem já venceu um personagem pode enfrentá-lo de novo, mesmo com outro antes dele na ordem" do
    veterano = player("Veterano", beaten: %w[blair])

    assert unlocked?(veterano, "blair")
    assert_not unlocked?(veterano, "hassleberry")
  end

  it "o próximo rival sugerido é o da época da última vitória; sem vitória, o primeiro do DM" do
    novato = player("Novato")
    kite = player("Kite", beaten: %w[tea bronk])
    suggested = ->(user) { Characters::Progress.new(user).suggested }

    assert_equal "tea", suggested.call(novato).id
    assert_equal "zexal", suggested.call(kite).era
    kite.character_wins.find_by!(character: "tea").increment!(:wins, touch: true)
    assert_equal "mokuba", suggested.call(kite).id
  end

  it "com o VRAINS escondido, a trilha completa volta para a primeira que ainda tem rival, e com todas as outras ninguém" do
    zexal, arcv = %w[zexal arcv].map { |era| Characters::Roster.trail(era).map(&:id) }
    everyone = Characters::Roster.shown_to(nil).map(&:id)

    assert_equal "tea", Characters::Progress.new(player("Yuma", beaten: zexal)).suggested.id
    assert_equal "tea", Characters::Progress.new(player("Yuya", beaten: arcv)).suggested.id
    assert_nil Characters::Progress.new(player("Campeao", beaten: everyone)).suggested
  end

  it "com o VRAINS aberto, a trilha completa leva à da época seguinte; depois da última, à primeira; com todas, ninguém" do
    VrainsEra.stubs(:open?).returns(true)
    beaten = ->(era) { Characters::Roster.trail(era).map(&:id) }
    everyone = Characters::Roster.all.map(&:id)

    assert_equal "gong", Characters::Progress.new(player("Yuma", beaten: beaten.call("zexal"))).suggested.id
    assert_equal "hanoi", Characters::Progress.new(player("Yuya", beaten: beaten.call("arcv"))).suggested.id
    assert_equal "tea", Characters::Progress.new(player("Yusaku", beaten: beaten.call("vrains"))).suggested.id
    assert_nil Characters::Progress.new(player("Campeao", beaten: everyone)).suggested
  end
end
