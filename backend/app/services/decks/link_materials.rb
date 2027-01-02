module Decks
  class LinkMaterials
    INCLUDING = /,? including /
    EXCEPT = /,? except .*/
    SUMMONED = %r{Normal Summoned(?:/Set)? }
    SAME = /with the same (Type|Attribute|Level)\b/
    OUT_OF_REACH = /from the Extra Deck|Extra Monster Zone|including a Token|same \w+ and/
    VALUES = { "Type" => CardFilter::RACES, "Attribute" => CardFilter::ATTRIBUTES, "Level" => (1..12).map { |level| "Level #{level}" } }.freeze

    attr_reader :helper

    def initialize(text, link)
      @text = text
      @most, included = text.sub(EXCEPT, "").sub(SUMMONED, "").split(INCLUDING)
      included = Request.new(included) if included
      @helper = included if included&.extra?
      @included = [ included ].compact - [ @helper ]
      @amount = link - @included.size
    end

    def parts = @parts ||= [ most(@most), *@included ]
    def choices = @choices ||= possible? ? kinds.map { |kind| [ most(kind), *@included ] } : []

    private

    def most(kind) = Request.new(kind, amount: @amount)
    def possible? = !@text.match?(OUT_OF_REACH) && !parts.first.extra?

    def kinds
      same = @text[SAME, 1]
      same ? VALUES.fetch(same).map { |value| @most.sub(/monsters?/i) { |word| "#{value} #{word}" } } : [ @most ]
    end
  end
end
