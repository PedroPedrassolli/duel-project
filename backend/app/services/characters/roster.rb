module Characters
  module Roster
    FILE = Rails.root.join("db/seeds/jogo/personagens.yml")
    MAXIMUM_BONUS = 840

    Group = Data.define(:id, :name, :skill)
    Deck = Data.define(:name, :level, :source, :swaps, :main, :extra) do
      def card_names = (main.keys + extra.keys).uniq
    end
    Character = Data.define(:id, :position, :name, :group, :description, :signature, :deck, :victory_bonus) do
      def skill = group.skill
    end

    module_function

    def all = @all ||= load

    def find(id) = all.find { |character| character.id == id }

    def name_of(id) = find(id)&.name || id

    def after(character) = all[character.position]

    def before(character) = (all[character.position - 2] if character.position > 1)

    def load
      data = YAML.safe_load_file(FILE)
      groups = data["grupos"].to_h { |group| [ group["id"], Group.new(id: group["id"], name: group["nome"], skill: group["computador"]) ] }
      total = data["personagens"].size
      data["personagens"].each_with_index.map do |character, index|
        Character.new(id: character["id"], position: index + 1, name: character["nome"], group: groups.fetch(character["grupo"]),
                      description: character["descricao"], signature: character["carta_simbolo"], deck: deck(character["deck"]),
                      victory_bonus: (MAXIMUM_BONUS * (index + 1)).fdiv(total).round)
      end.freeze
    end

    def deck(data)
      cards = ->(rows) { rows.to_a.to_h { |row| [ row["nome"], row["quantidade"] ] } }
      Deck.new(name: data["nome"], level: data["nivel"], source: data["fonte"], swaps: data["trocas"].to_a,
               main: cards.call(data["principal"]), extra: cards.call(data["extra"]))
    end
  end
end
