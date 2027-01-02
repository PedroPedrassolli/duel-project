module Decks
  class Purpose
    MATERIALS = /\A(?:\d|"|.*\s\+\s)/
    SENTENCES = /(?<=\.)\s+|\n+|(?=●)/
    UP_TO = /\bup to \d+/i
    LIST = /"[^"]+"(?:(?:, (?:or |and )?| or | and )"[^"]+")*/
    ASIDE = /\([^)]*\)|,? (?:except|other than) (?:this card|#{LIST})|that (?:specifically )?(?:uses?|lists?|mentions?)[^.;,]*/
    NOT_A_NAME = /\b(?:cards?|monsters?|damage)\b|(?:Token|Counter)s?"\z/
    BONUS = /[,;] (?:(?:and|then|also|but) )+(?:if you do, )?(?:then )?you can\b.*/
    LIMITS = /\A(?:You can only (?!activate this card|equip)|There can only be|You cannot|Your opponent cannot|Cannot|This card(?:'s| cannot)|It cannot|They cannot|Its? )/
    ONLY_IF = /\A(?:You can only (?:activate this card|equip)|Activate (?:this card )?(?:only|by)|Equip only|Can only be activated|You must (?:also )?control)|there (?:is|are) no (?:face-up )?"|is not (?:face-up )?on the field|must be on the field/
    OR_DIES = /\AIf (?:there is no|you do not control)\b.*\bdestroy this card/
    SUMMON_ONLY = /\A(?:Must |Cannot be (?:Summoned|Normal|Special)|This (?:card|monster) can(?:not| only) be (?:[A-Z][a-z]+ )?Summoned|Can(?:not)? only be)/
    ALSO = /you can also use|Summoned by this card's effect/
    SAID_ANOTHER_WAY = {
      /2 Tributes for the Tribute Summon of an? / => "a Level 7 or higher ",
      /any 1 (?:other )?Fusion[- ]Material(?: Monster)?/ => "1 Fusion Monster",
      /(?:as (?:an? )?|for an? )(Fusion|Synchro|Xyz|Link)[- ](?:Summon|Material)(?: Monster)?s?\b/ => "for 1 \\1 Monster"
    }.freeze
    CHOICES = /(?:following|these) effects/
    OPENS = /\A(?:●|You can (?!only)|Once|If |When|During |While |Each |Every |The first time|As long as|At the |All |Any |Neither |Your opponent|After |Before |FLIP)/
    LEAVING = /\A(?:If|When) [^:,]*(?:sent|destroyed|leaves|removed|banished|Tributed)[^:]*[:,]|\AYou can banish this card from your G|\A(?:If|During) [^:]*this card is in your G/

    attr_reader :gates, :uses

    def initialize(card)
      @monster = card.card_type == "Monster"
      @gates = []
      @uses = []
      @calls_itself = card.text.to_s.match?(/"#{Regexp.escape(card.name)}"[^.;]* from your [^.;]*Deck/)
      sentences(card).each { |sentence| read(sentence) }
    end

    def choices = @choices ||= uses.empty? ? [ gates ] : uses.map { |use| (gates + use).uniq(&:text) }
    def requests = choices.flatten
    def calls_itself? = @calls_itself && uses.one?

    private

    def sentences(card)
      return [] if @monster && !card.monster_types.intersect?([ "Effect", *Validator::EXTRA_DECK_TYPES ])

      text = Traits.without_own_name(card).gsub(CardFilter::QUOTED) { |name| name.match?(NOT_A_NAME) ? "" : name }.gsub(ASIDE, "").gsub(UP_TO, "1")
      text = SAID_ANOTHER_WAY.reduce(text) { |said, (pattern, plain)| said.gsub(pattern, plain) }
      text = text.lines.drop(1).join if card.extra_deck? && text.match?(MATERIALS)
      text.gsub(/"#{Regexp.escape(card.name)}"/i, "").split(SENTENCES).map(&:strip).reject(&:empty?)
    end

    def read(sentence)
      asked = Requests.in(sentence.sub(BONUS, ""))
      if only_if?(sentence) then @gates += asked
      elsif sentence.match?(LIMITS) || sentence.match?(ALSO) || late?(sentence) then nil
      elsif sentence.match?(OPENS) || @uses.empty? then @uses << asked
      else @uses.last.concat(asked)
      end
    end

    def only_if?(sentence) = sentence.match?(ONLY_IF) || sentence.match?(OR_DIES) || sentence.match?(CHOICES) || (@monster && sentence.match?(SUMMON_ONLY))
    def late?(sentence) = !@monster && @uses.any? && sentence.match?(LEAVING)
  end
end
