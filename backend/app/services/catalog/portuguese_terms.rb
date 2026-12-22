module Catalog
  module PortugueseTerms
    TERMS = YAML.safe_load_file(Rails.root.join("db/seeds/jogo/correcoes_do_portugues.yml")).freeze
    QUOTED = /"[^"]*"/
    WRONG = /(?<![[:alpha:]])(?:#{Regexp.union(TERMS.keys.sort_by { |term| -term.size }).source})(?![[:alpha:]])/i

    module_function

    def call(text) = text&.gsub(/#{QUOTED}|#{WRONG}/) { |found| found.start_with?('"') ? found : fix(found) }

    def fix(found)
      TERMS[found] || TERMS.fetch(found.downcase) { return found }.then { |term| found.match?(/\A[[:upper:]]/) ? term.upcase_first : term }
    end
  end
end
