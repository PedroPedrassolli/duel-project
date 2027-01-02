module Decks
  class DestinyMarks
    AMOUNT = 3
    RESCUES = 2

    def initialize(main, theme, points)
      @main = main
      @theme = theme
      @points = points
    end

    def cards = (rescues + strongest.select { |traits| @theme.ours?(traits) } + strongest).uniq.first(AMOUNT)

    private

    def rescues
      @main.select { |traits| traits.support? && Staples.points.key?(traits.name) }.max_by(RESCUES) { |traits| [ Staples.points[traits.name], traits.name ] }
    end

    def strongest = @strongest ||= @main.reject { |traits| traits.tribute? || traits.needs_all? }.sort_by { |traits| [ -@points.of(traits), traits.name ] }
  end
end
