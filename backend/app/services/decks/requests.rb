module Decks
  module Requests
    NAME = /"[^"]+"/
    AND_OR = %r{(?:, (?:(?:and/)?or )?| (?:and/)?or )(?:\d+ |an? )?}
    LIST = /#{NAME}(?:#{AND_OR}#{NAME})*/
    LEVEL = /(?:Level|Rank) \d+(?: or (?:lower|higher))?/
    WORDS = (Request::TYPES + Request::PROPERTIES + CardFilter::RACES + CardFilter::ATTRIBUTES).uniq.join("|")
    TRAIT = /(?:#{LEVEL}|(?:non-)?(?:#{WORDS})(?:-Type|-Attribute)?)/
    TRAITS = /#{TRAIT}(?:(?:,? (?:and\/)?or |, | )#{TRAIT})*/
    AMOUNT = /\d+(?: or more|\+| x)? /
    PLACE = /(?:face-(?:up|down) )?(?:(?:Attack|Defense) Position )?/
    NOUN = %r{(?:monsters?|cards?|Spell/Trap(?: Cards?)?|Spells?(?: and Traps?| Cards?)?|Traps?(?: Cards?)?|Tuners?)}i
    FORCE = /(?: #{Request::FORCE})?/
    NAMED = /(?:#{AMOUNT})?#{PLACE}(?:#{TRAITS} )?#{LIST}(?: #{TRAITS})?(?: #{NOUN}#{FORCE})?/
    PLAIN = /(?<!that )(?<!those )(?:#{AMOUNT})?#{PLACE}#{TRAITS} #{NOUN}#{FORCE}/
    CLAUSE = /[;:,]| then | and /
    AGAINST = /opponent|destroy(?!ed)|cannot|negate|lose/i
    YOURS = /\byou control\b/

    module_function

    def phrases(pattern, text) = text.to_enum(:scan, pattern).map { Regexp.last_match[0] }

    def in(sentence)
      plain = sentence.gsub(NAMED, "¤").split(CLAUSE).reject { |clause| clause.match?(AGAINST) && !clause.match?(YOURS) }.flat_map { |clause| phrases(PLAIN, clause) }
      (phrases(NAMED, sentence) + plain).uniq.map { |phrase| Request.new(phrase) }
    end
  end
end
