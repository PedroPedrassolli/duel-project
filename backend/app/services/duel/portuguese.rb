module Duel
  module Portuguese
    DIRECTORY = Rails.root.join("db/seeds/jogo")

    module_function

    def phrase(english)
      portuguese = phrases[key(english)]
      return english unless portuguese

      english.end_with?("?") ? "#{portuguese}?" : portuguese
    end

    def phrase?(english) = phrases.key?(key(english))
    def token(code) = tokens[code]
    def key(english) = Digest::SHA256.hexdigest(english.squish.downcase.sub(/[.?!]+\z/, "").strip).first(12)
    def phrases = @phrases ||= YAML.safe_load_file(DIRECTORY.join("frases_dos_efeitos.yml"))
    def tokens = @tokens ||= YAML.safe_load_file(DIRECTORY.join("fichas.yml"))
  end
end
