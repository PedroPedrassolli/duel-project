module Characters
  module Roster
    FILES = %w[personagens novos_personagens].map { |name| Rails.root.join("db/seeds/jogo/#{name}.yml") }.freeze
    DM_FILE = Rails.root.join("db/seeds/jogo/personagens_dm.yml")
    FIRST_MULTIPLIER = 40

    Group = Data.define(:id, :name, :short, :skill, :era, :rehearses)
    Deck = Data.define(:name, :level, :source, :swaps, :main, :extra) do
      def card_names = (main.keys + extra.keys).uniq
    end
    Character = Data.define(:id, :position, :name, :group, :description, :signature, :prize, :upcoming, :deck, :skill, :rehearses) do
      def era = group.era
      def victory_bonus = prize || (position * (FIRST_MULTIPLIER + position - 1))
    end

    module_function

    def all(dm: true) = (@all ||= {})[dm] ||= load(dm ? [ DM_FILE, *FILES ] : FILES)

    def of(user) = all(dm: DmEra.open_to?(user))

    def shown_to(user) = NewEras.open_to?(user) ? of(user) : of(user).reject(&:upcoming)

    def seen_by(user, id) = of(user).find { |character| character.id == id } || find(id)

    def find(id) = all.find { |character| character.id == id }

    def find_for(user, id) = shown_to(user).find { |character| character.id == id }

    def name_of(id) = find(id)&.name || id

    def after(character) = trail(character.era)[character.position]

    def before(character) = (trail(character.era)[character.position - 2] if character.position > 1)

    def trail(era) = all.select { |character| character.era == era }

    def load(files) = files.flat_map { |file| characters(YAML.safe_load_file(file)) }.freeze

    def characters(data)
      groups = data["grupos"].to_h { |group| [ group["id"], group(group) ] }
      data["personagens"].group_by { |character| groups.fetch(character["grupo"]).era }.values.flat_map do |trail|
        trail.each_with_index.map { |character, index| character(character, groups.fetch(character["grupo"]), index + 1) }
      end
    end

    def group(data)
      Group.new(id: data["id"], name: data["nome"], short: data["curto"], skill: data["computador"], era: data["era"] || DmEra::JOINED,
                rehearses: data["ensaia"] == true)
    end

    def character(data, group, position)
      Character.new(id: data["id"], position:, name: data["nome"], group:, description: data["descricao"], signature: data["carta_simbolo"],
                    prize: data["premio"], upcoming: [ DmEra::ID, DmEra::JOINED ].exclude?(group.era), deck: deck(data["deck"]),
                    skill: data.fetch("computador", group.skill), rehearses: data.fetch("ensaia", group.rehearses))
    end

    def deck(data)
      cards = ->(rows) { rows.to_a.to_h { |row| [ row["nome"], row["quantidade"] ] } }
      Deck.new(name: data["nome"], level: data["nivel"], source: data["fonte"], swaps: data["trocas"].to_a,
               main: cards.call(data["principal"]), extra: cards.call(data["extra"]))
    end
  end
end
