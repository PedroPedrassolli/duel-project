module Matches
  class ZoneChoice
    MONSTERS = Duel::Query::MONSTERS
    SPELLS = Duel::Query::SPELLS
    FACE_UP = Duel::Events::FACE_UP
    LINK = Duel::CardDatabase::TYPE_LINK
    MONSTER = 0x1

    def self.advise(engine, prompt, messages)
      return prompt unless prompt&.fetch(:type) == :select_place

      placing = Duel::MessageParser.last_hint(messages, prompt)
      prompt.merge(placing:, suggested: new(engine, prompt, placing).suggested).compact
    end

    def initialize(engine, prompt, placing)
      @engine = engine
      @team = prompt[:player]
      @free = AutoPlace.free(prompt)
      @placing = placing
    end

    def suggested = (@free.max_by { |zone| score(*zone) } if matters?)

    def matters? = @free.many? && (link?(@placing) || splits?(extra_zones) || splits?(pointed_zones) || columns?)

    private

    def splits?(zones) = zones.any? && zones.size < @free.size

    def extra_zones = @free.select { |_team, location, sequence| location == MONSTERS && Duel::LinkArrows.extra?(sequence) }

    def pointed_zones = @free.select { |team, location, sequence| location == MONSTERS && pointed.any? { |_owner, zone| zone == [ team, sequence ] } }

    def score(team, location, sequence)
      return 0 unless location == MONSTERS
      return empty_ahead(team, sequence) if link?(@placing)

      owners = pointed.filter_map { |owner, zone| owner if zone == [ team, sequence ] }
      (owners.include?(@team) ? 2 : 0) - (owners.include?(1 - @team) ? 1 : 0)
    end

    def empty_ahead(team, sequence)
      ahead = Duel::LinkArrows.zones(team, sequence, data(@placing).link_marker)
      own = ahead.count { |zone| zone.first == @team && !Duel::LinkArrows.extra?(zone.last) && monsters(@team)[zone.last].nil? }
      (own * 2) + (Duel::LinkArrows.extra?(sequence) ? 1 : 0)
    end

    def pointed
      @pointed ||= [ 0, 1 ].flat_map do |team|
        monsters(team).each_with_index.flat_map do |card, sequence|
          next [] unless card && link?(card[:code])

          Duel::LinkArrows.zones(team, sequence, data(card[:code]).link_marker).flat_map do |zone|
            [ zone, Duel::LinkArrows.same_place(zone) ].compact.map { |place| [ team, place ] }
          end
        end
      end
    end

    def columns? = [ @placing, *own_codes, *rival_codes ].compact.uniq.any? { |code| Duel::ColumnCards.include?(code) }

    def own_codes = (monsters(@team) + spells(@team) + hand_monsters).compact.pluck(:code)

    def hand_monsters = @engine.query_table(@team, Duel::Query::HAND).select { |card| card[:type].anybits?(MONSTER) }

    def rival_codes = (monsters(1 - @team) + spells(1 - @team)).compact.select { |card| card[:position].anybits?(FACE_UP) }.pluck(:code)

    def monsters(team) = (@monsters ||= {})[team] ||= @engine.query_table(team, MONSTERS)

    def spells(team) = @engine.query_table(team, SPELLS)

    def link?(code) = data(code)&.type.to_i.anybits?(LINK)

    def data(code) = (Duel::Engine.cards.find(code) if code.to_i.positive?)
  end
end
