module Characters
  module Roster
    FILES = %w[personagens novos_personagens].map { |name| Rails.root.join("db/seeds/jogo/#{name}.yml") }.freeze
    DM_FILE = Rails.root.join("db/seeds/jogo/personagens_dm.yml")
    FIRST_MULTIPLIER = 40

    Group = Data.define(:id, :name, :short, :skill, :era, :rehearses)
    Deck = Data.define(:name, :level, :source, :swaps, :main, :extra) do
      def card_names = (main.keys + extra.keys).uniq
    end
    Character = Data.define(:id, :position, :previous, :following, :name, :group, :description, :signature, :prize, :upcoming, :deck, :skill, :rehearses) do
      def era = group.era
      def victory_bonus = prize || (position * (FIRST_MULTIPLIER + position - 1))
    end

    module_function

    def all(dm: true) = (@all ||= {})[dm] ||= load(dm ? [ DM_FILE, *FILES ] : FILES, dm:)

    def of(user) = all(dm: DmEra.open_to?(user))

    def shown_to(user) = NewEras.open_to?(user) ? of(user) : of(user).reject(&:upcoming)

    def seen_by(user, id) = of(user).find { |character| character.id == id } || find(id)

    def find(id) = all.find { |character| character.id == id }

    def find_for(user, id) = shown_to(user).find { |character| character.id == id }

    def name_of(id) = find(id)&.name || id

    def after(character) = find(character.following)

    def before(character) = find(character.previous)

    def trail(era) = all.select { |character| character.era == era }

    def load(files, dm:)
      data = files.map { |file| YAML.safe_load_file(file) }
      groups = data.flat_map { |file| file["grupos"] }.to_h { |group| [ group["id"], group(group, dm:) ] }
      trails = data.flat_map { |file| file["personagens"] }.group_by { |character| groups.fetch(character["grupo"]).era }
      trails.values.flat_map { |trail| characters(trail, groups) }.freeze
    end

    def characters(trail, groups)
      neighbors = [ nil, *trail.pluck("id"), nil ].each_cons(3)
      trail.zip(neighbors).each_with_index.map do |(data, (previous, _id, following)), index|
        character(data, groups.fetch(data["grupo"]), position: index + 1, previous:, following:)
      end
    end

    def group(data, dm:)
      era = data["era_com_dm"] if dm
      Group.new(id: data["id"], name: data["nome"], short: data["curto"], skill: data["computador"], era: era || data["era"] || DmEra::JOINED,
                rehearses: data["ensaia"] == true)
    end

    def character(data, group, **place)
      Character.new(id: data["id"], **place, name: data["nome"], group:, description: data["descricao"], signature: data["carta_simbolo"],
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
