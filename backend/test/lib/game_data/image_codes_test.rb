require "test_helper"
require "open3"

describe "bin/image-codes" do
  it "lê o texto da época fora do Rails, como no workflow das imagens" do
    script = <<~RUBY
      require_relative "lib/game_data/wikitext"
      print GameData::Wikitext.errata_versions("== English ==\\n| lore1 = Old text.\\n| cap1 = [[MRD-069]]\\n").first[:texto]
    RUBY
    output, status = Open3.capture2e("ruby", "-e", script, chdir: Rails.root.to_s)

    _(status.success?).must_equal true, output
    _(output).must_equal "Old text."
  end
end
