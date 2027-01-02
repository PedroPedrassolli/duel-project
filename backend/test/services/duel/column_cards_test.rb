require "test_helper"

class Duel::ColumnCardsTest < ActiveSupport::TestCase
  USES_PLACE = /SelectDisableField|SwapSequence|IsSequence\(|GetSequence\(\)\s*(?:[-+]|==\s*[0-4]\b)|=\s*\w+(?::\w+\(\))*:GetSequence\(\)|Label\(\w+(?::\w+\(\))*:GetSequence|<<\s*\(?\w+:GetSequence/
  PLACE_IS_CHOSEN_LATER = [
    "Castle Link", "Column Switch", "Crusadia Spatha", "Dai Dance", "Excode Talker", "Gouki The Solid Ogre", "Ground Collapse", "Link Back",
    "Mystical Cards of Light", "Number 57: Tri-Head Dust Dragon", "Numbing Grub in the Ice Barrier", "Ojama King", "Ojama Knight",
    "Seismic Shockwave", "Trancefamiliar", "Wattkinetic Puppeteer", "World Legacy Guardragon", "World Legacy's Nightmare", "Zany Zebra"
  ].freeze
  PLACE_OF_ANOTHER_CARD = [
    "Centerfrog", "Dimensionhole", "Ghostrick Socuteboss", "Gouki Thunder Ogre", "Knightmare Goblin", "Magical Merchant", "Monster Gate",
    "Ninjitsu Art of Shadow Sealing", "Reasoning", "Rescue Ferret", "Straight Flush", "Summon Reactor・SK", "Super Vehicroid - Mobile Base",
    "Tindangle Base Gardna"
  ].freeze

  def code(name) = GoalPuzzle.code(name)
  def column?(name) = Duel::ColumnCards.include?(code(name))
  def open_era = Current.game_settings = GameSettings::DEFAULTS.merge("vrains" => { "access" => "everyone" })

  it "reconhece quem depende da coluna ou da zona em que entra" do
    names = [ "Mekk-Knight Blue Sky", "Magical Musketeer Caspar", "The Weather Snowy Canvas", "Infinite Impermanence", "Star Staring Starling" ]

    assert_equal [ true ] * names.size, names.map { |name| column?(name) }
    assert_equal [ false ] * 3, [ "Decode Talker", "Gemini Elf", "Dark Magician" ].map { |name| column?(name) }
  end

  it "as quatro de antes do VRAINS só perguntam a zona quando a época abre para todos" do
    names = [ "Alien Infiltrator", "Blasting Fuse", "Rampaging Rhynos", "Storm Shooter" ]

    assert_equal [ false ] * 4, names.map { |name| column?(name) }
    open_era
    assert_equal [ true ] * 4, names.map { |name| column?(name) }
  end

  it "carta do catálogo que usa o lugar no campo está na regra, ou tem um motivo para não estar" do
    using = PoolCards.pool.keys.select { |name| Duel::Engine.scripts.read("c#{code(name)}.lua").to_s.gsub(/--.*/, "").match?(USES_PLACE) }

    open_era

    assert_empty using.reject { |name| column?(name) } - PLACE_IS_CHOSEN_LATER - PLACE_OF_ANOTHER_CARD
    assert_empty (PLACE_IS_CHOSEN_LATER + PLACE_OF_ANOTHER_CARD).select { |name| column?(name) }
  end
end
