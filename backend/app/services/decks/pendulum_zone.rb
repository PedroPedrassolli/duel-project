module Decks
  class PendulumZone
    def initialize(only, companies)
      @only = only
      @companies = companies
      @numbers = {}
      @summons = {}
    end

    def numbers(traits) = @numbers[traits] ||= fits?(traits) ? traits.scale.values.select { |value| @companies.include?(value.company) }.map(&:number) : []
    def summons?(traits) = @summons.fetch(traits) { @summons[traits] = traits.monster? && !traits.needs_all? && (@only.empty? || traits.named?(@only)) }

    private

    def fits?(traits) = traits.scale && !traits.extra? && allows?(traits.scale.only)
    def allows?(only) = only.empty? || (@only.any? && (@only - only).empty?)
  end
end
