require "test_helper"

class Shop::CodeTest < ActiveSupport::TestCase
  include CatalogFixture

  let(:user) { User.create!(email: "jaden@example.com", password: "duelista123", nickname: "JadenYuki", age_group: "18+") }
  let(:disc) do
    { "id" => "disco", "codigo" => "← → ○",
      "premio" => { "dp" => 10_000, "cartas" => [ "Trap Hole", "Clear Wall" ] } }
  end

  before do
    load_catalog
    Shop::Code.stubs(:all).returns([ disc, { "id" => "so_pacote", "codigo" => "↑ ↓" } ])
    { "Pack B" => "disco", "Flag" => "so_pacote" }.each do |pack, code|
      Pack.find_by!(name: pack).update!(availability: { "regra" => "qualquer", "regras" => [ { "regra" => "codigo", "codigo" => code }, { "regra" => "nivel", "nivel" => 90 } ] })
    end
  end

  def owned = user.collection_cards.joins(:card).pluck("cards.name", :quantity).sort

  it "na primeira vez libera os pacotes, paga o DP fora do nível e dá uma cópia de cada carta" do
    result = Shop::Code.redeem(user, "←→○")

    assert_equal [ [ "Pack B" ], false, 10_000, [ "Clear Wall", "Trap Hole" ] ], [ *result.values_at(:packs, :again, :dp), result[:cards].pluck(:name).sort ]
    assert_equal [ [ "Clear Wall", 1 ], [ "Trap Hole", 1 ] ], owned
    assert_equal [ 10_000, 0, [ "secret_code" ] ], [ Economy::Ledger.balance(user), user.reload.dp_earned, user.dp_transactions.pluck(:reason) ]
  end

  it "depois disso, o mesmo código só confirma os pacotes" do
    Shop::Code.redeem(user, "← → ○")

    assert_no_queries_match(/INSERT INTO "code_unlocks"/) do
      assert_equal({ packs: [ "Pack B" ], again: true, dp: 0, cards: [] }, Shop::Code.redeem(user, "←→○"))
    end
    assert_equal [ 10_000, [ [ "Clear Wall", 1 ], [ "Trap Hole", 1 ] ] ], [ Economy::Ledger.balance(user), owned ]
  end

  it "código sem prêmio só libera; código que não existe não grava nada" do
    assert_equal({ packs: [ "Flag" ], again: false, dp: 0, cards: [] }, Shop::Code.redeem(user, "↑↓"))
    assert_nil Shop::Code.redeem(user, "↓↑")
    assert_equal [ [ "↑↓" ], 0 ], [ user.code_unlocks.pluck(:code), Economy::Ledger.balance(user) ]
  end

  it "guarda o código digitado, que é o que a regra do pacote confere pelo id" do
    Shop::Code.redeem(user, "← → ○")

    assert_equal [ Shop::Code.unlock_key("disco") ], user.code_unlocks.pluck(:code)
    assert_nil Shop::Code.unlock_key("nenhum")
  end
end
