module Decks
  class Materials
    PARTS = /\s\+\s/
    MOST = 3
    TUNER = /(?<!non-)Tuner/

    def initialize(target)
      @parts = target.materials.split(PARTS).map { |text| [ text, CardFilter.new(text) ] }
    end

    def in?(monsters) = @parts.all? { |_text, filter| monsters.any? { |traits| traits.monster? && filter.accepts?(traits) } }
    def pieces(monsters) = @parts.map { |text, filter| [ text[/\d/].to_i.clamp(1, MOST), monsters.select { |traits| filter.accepts?(traits) } ] }
    def accepts?(traits) = piece?(traits) { true }
    def tuner?(traits) = traits.tuner? && piece?(traits) { |text| text.exclude?("non-Tuner") }
    def other?(traits) = !traits.tuner? && piece?(traits) { |text| !text.match?(TUNER) }

    private

    def piece?(traits) = traits.monster? && @parts.any? { |text, filter| yield(text) && filter.accepts?(traits) }
  end
end
