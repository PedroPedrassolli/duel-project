module Lessons
  module Book
    FILE = Rails.root.join("db/seeds/jogo/licoes.yml")
    Step = Data.define(:text, :play, :alone)
    Lesson = Data.define(:id, :trail, :name, :summary, :lp, :table, :steps, :opponent_plays, :ending) do
      def zone(side, zone) = table.dig(side, zone).to_a
      def deck(side) = zone(side, "deck")
      def card_names
        table.values.flat_map(&:values).flatten.flat_map { |entry| entry.is_a?(Hash) ? entry.keys : entry }.push(Recording::FILLER).uniq
      end
    end

    module_function

    def all = @all ||= YAML.safe_load_file(FILE).fetch("licoes").map { |data| lesson(data) }.freeze

    def find(id) = all.find { |lesson| lesson.id == id }

    def lesson(data)
      Lesson.new(id: data["id"], trail: data["trilha"], name: data["nome"], summary: data["resumo"], lp: data["pv"],
                 table: data["mesa"], steps: data["passos"].map { |step| Step.new(text: step["fala"], play: step["jogada"], alone: step["sozinho"] == true) },
                 opponent_plays: data["oponente"].to_a, ending: data["fim"])
    end
  end
end
