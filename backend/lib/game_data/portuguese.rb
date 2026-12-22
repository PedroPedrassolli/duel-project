module GameData
  class Portuguese
    FOLDER = Rails.root.join("vendor/engine/CardScripts")
    SCRIPTS = %w[official pre-errata unofficial].freeze
    SHARED = %w[utility.lua proc_pendulum.lua cards_specific_functions.lua].freeze
    PHRASE = /Stringid\(\s*(\d{5,9}|[A-Z][A-Z_]+)\s*,/
    TOKEN = /\bid\s*\+\s*(\d+)|\b(\d{5,9}|TOKEN_\w+)\b/

    def initialize(codes, database: Duel::Engine.cards, texts: Duel::Portuguese)
      @codes = codes
      @database = database
      @texts = texts
    end

    def missing_phrases
      (@codes | borrowed).flat_map { |code| @database.strings(code).compact_blank }.uniq.reject { |phrase| @texts.phrase?(phrase) }
    end

    def missing_tokens = tokens.reject { |code| @texts.token(code) }

    private

    def borrowed
      texts = scripts.values + SHARED.map { |file| FOLDER.join(file).read }
      texts.flat_map { |script| script.scan(PHRASE).flatten }.uniq.filter_map { |value| number(value) }
    end

    def tokens
      created = scripts.flat_map do |code, script|
        script.scan(TOKEN).map { |offset, value| offset ? code + offset.to_i : number(value) }
      end
      (created.compact.uniq - @codes).select { |code| @database.find(code)&.type.to_i.anybits?(Duel::CardSummary::TOKEN) }
    end

    def number(value) = value.match?(/\A\d/) ? value.to_i : constants[value]

    def constants
      @constants ||= FOLDER.glob("*.lua").flat_map { |file| file.read.scan(/^([A-Z]\w+)\s*=\s*(\d{5,9})\b/) }.to_h.transform_values(&:to_i)
    end

    def scripts = @scripts ||= @codes.index_with { |code| script(code) }

    def script(code) = SCRIPTS.map { |folder| FOLDER.join(folder, "c#{code}.lua") }.find(&:exist?)&.read.to_s
  end
end
