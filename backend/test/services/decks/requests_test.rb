require "test_helper"

class Decks::RequestsTest < ActiveSupport::TestCase
  def texts(sentence) = Decks::Requests.in(sentence).map(&:text)

  it "acha os pedidos por nome, com a quantidade e a lista inteira" do
    assert_equal [ "1 \"Neo-Spacian\" monster", "\"Neo Space\"" ], texts("Send 1 \"Neo-Spacian\" monster to the GY, then activate \"Neo Space\"")
    assert_equal [ "5 \"Neos\", \"Neo-Spacian\", or \"HERO\" monsters" ], texts("Shuffle 5 \"Neos\", \"Neo-Spacian\", or \"HERO\" monsters into the Deck")
  end

  it "acha os pedidos por nível, raça, atributo e tipo" do
    assert_equal [ "1 Level 4 or lower Warrior monster" ], texts("Add 1 Level 4 or lower Warrior monster from your Deck to your hand")
    assert_equal [ "1 LIGHT monster", "1 DARK monster" ], texts("Banish 1 LIGHT monster and 1 DARK monster from your GY")
    assert_equal [ "3 face-up Continuous Spells" ], texts("Special Summoned by sending 3 face-up Continuous Spells you control to the GY")
    assert_equal [ "1 Field Spell" ], texts("Add 1 Field Spell from your Deck to your hand")
  end

  it "o que é do rival, ou o que a carta destrói ou impede, não é pedido" do
    assert_empty texts("Destroy 1 Dragon monster")
    assert_equal [ "Gemini monster" ], texts("Activate only when a Gemini monster is destroyed by battle")
    assert_equal [ "face-up Level 4 or lower Toon monster" ], texts("When an opponent's monster attacks a face-up Level 4 or lower Toon monster you control")
    assert_empty texts("target 1 Effect Monster your opponent controls")
    assert_equal [ "1 Dragon monster" ], texts("Tribute 1 Dragon monster; destroy 1 Fiend monster")
  end
end
