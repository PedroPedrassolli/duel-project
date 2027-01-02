module Duel
  class View
    FACE_DOWN = 0x2 | 0x8
    DEFENSE = 0x4 | 0x8
    PHASES = { 0x01 => "draw", 0x02 => "standby", 0x04 => "main1", 0x100 => "main2", 0x200 => "end" }.freeze
    BATTLE = 0x08 | 0x10 | 0x20 | 0x40 | 0x80
    PROMPT_LISTS = %i[summonable spsummonable repositionable msetable ssetable activatable attackable
                      cards must selectable unselectable chains].freeze
    CODE_KEYS = %i[code codes deck_top overlay cannot_attack].freeze
    PENDULUM = 0x1000000
    ATTACK_TARGET_HINT = 549
    ZONES = { Query::MONSTERS => "monsters", Query::SPELLS => "spells" }.freeze

    def self.phase_name(phase) = phase.anybits?(BATTLE) ? "battle" : PHASES[phase]

    def initialize(engine, viewer, catalog: Catalog::Snapshot.current)
      @engine = engine
      @viewer = viewer
      @catalog = catalog
    end

    def to_h(turn:, turn_team:, phase:, prompt:, prompt_team:, events: [], chain: [], hints: [])
      @hints = hints
      @attackers = prompt[:attackable]&.pluck(:sequence) if prompt && prompt_team == @viewer
      view = { you: @viewer, pendulum: (true if @engine.pendulum?), links: (true if @engine.links?), turn:, turn_team:, phase: View.phase_name(phase), sides:, waiting_for: prompt_team,
               prompt: (mask(prompt) if prompt && prompt_team == @viewer),
               events: events.map { |event| Events.mask(event, @viewer) }, chain: chain.map { |link| with_text(link) } }.compact
      cards = engine_cards(view)
      cards.empty? ? view : view.merge(cards:)
    end

    def sides
      field = @engine.query_field
      [ 0, 1 ].map { |team| side(team, field[team]) }
    end

    private

    def engine_cards(view)
      codes = Set.new
      collect_codes(view, codes)
      codes.reject { |code| code.zero? || @catalog.codes.include?(code) }.filter_map { |code| CardSummary.call(code) }
           .index_by { |card| card[:code] }
    end

    def collect_codes(value, codes)
      case value
      when Hash then value.each { |key, item| CODE_KEYS.include?(key) ? codes.merge(Array(item)) : collect_codes(item, codes) }
      when Array then value.each { |item| collect_codes(item, codes) }
      end
    end

    def side(team, counts)
      mine = team == @viewer
      spells = @engine.query_location(team, Query::SPELLS)
      {
        team:, lp: counts[:lp], deck: counts[:deck], deck_top: deck_top(team), extra: counts[:extra],
        hand: @engine.query_location(team, Query::HAND).map { |card| hand_card(card, mine) },
        monsters: field_row(monsters(team), mine, [ team, Query::MONSTERS ]),
        spells: field_row(spells.first(5), mine, [ team, Query::SPELLS ], monster: false),
        field_spell: field_card(spells[5], mine, [ team, Query::SPELLS, 5 ], monster: false),
        grave: @engine.query_location(team, Query::GRAVE).map { |card| { code: card[:code] } },
        banished: @engine.query_location(team, Query::BANISHED).map { |card| card[:public] || mine ? { code: card[:code] } : { hidden: true } },
        notes: note_texts([ team, nil, nil ]), locked: locked_zones(team),
        **extra_deck(team, mine)
      }.compact
    end

    def locked_zones(team)
      zones = @hints.to_a.select { |hint| hint[:kind] == "locked" && hint[:controller] == team }
      zones.map { |hint| hint.values_at(:location, :sequence) }.presence
    end

    def monsters(team) = @engine.query_location(team, Query::MONSTERS).first(@engine.monster_zones)

    def extra_deck(team, mine)
      cards = @engine.query_location(team, Query::EXTRA)
      shown = cards.map { |card| { code: card[:code], up: (true if card[:position].to_i.anybits?(Events::FACE_UP)) }.compact }
      mine ? { extra_cards: shown } : { extra_up: shown.select { |card| card[:up] }.presence }
    end

    def deck_top(team) = (@engine.query_location(team, Query::DECK).last&.dig(:code) if @engine.deck_reversed)

    def hand_card(card, mine)
      return { hidden: true } unless mine || card[:public]

      { code: card[:code], public: (true if mine && card[:public]) }.compact
    end

    def field_row(cards, mine, row, monster: true)
      cards.each_with_index.map { |card, sequence| field_card(card, mine, [ *row, sequence ], monster:) }
    end

    def field_card(card, mine, spot, monster: true)
      return if card.nil?

      face_down = card[:position].anybits?(FACE_DOWN)
      shown = { face_down:, defense: monster && card[:position].anybits?(DEFENSE) }
      return shown if face_down && !mine

      shown = shown.merge(code: card[:code], atk: card[:atk], **defense(card), **details(card, spot.first, monster))
      hint = hint_at(spot)
      shown = shown.merge(hint: with_limit(hint, card[:code])) if hint
      notes = note_texts(spot)
      shown = shown.merge(notes:) if notes
      cannot_attack = attack_blocker(*spot)
      shown = shown.merge(cannot_attack:) if cannot_attack
      control = control_at(spot) if card[:owner] && card[:owner] != spot.first
      control ? shown.merge(control:) : shown
    end

    def attack_blocker(team, location, sequence)
      return if @attackers.nil? || team != @viewer || location != Query::MONSTERS || @attackers.include?(sequence)

      @engine.attack_blocker(team, sequence)
    end

    def defense(card) = link?(card) ? {} : { def: card[:def] }

    def link?(card) = card[:type].to_i.anybits?(CardDatabase::TYPE_LINK)

    def details(card, team, monster)
      {
        level: (card[:level] if monster && changed_level?(card)),
        base_atk: (card[:base_atk] if monster && card[:base_atk] != card[:atk]),
        base_def: (card[:base_def] if monster && !link?(card) && card[:base_def] != card[:def]),
        overlay: card[:overlay].presence,
        scale: (card[:scale] if !monster && card[:type].to_i.anybits?(PENDULUM)),
        counters: (card[:counters] if card[:counters].to_i.positive?),
        owner: (card[:owner] if card[:owner] && card[:owner] != team),
        disabled: (true if card[:disabled]),
        links: links(card).presence
      }.compact
    end

    def changed_level?(card)
      return false unless card[:level].to_i.positive? && card[:position].anybits?(Events::FACE_UP)

      card[:level] != Engine.cards.find(card[:code])&.level
    end

    def links(card)
      [ card[:equip], *card[:targets] ].compact.filter_map do |place|
        zone = ZONES[place[:location]]
        { team: place[:controller], zone:, sequence: place[:sequence] } if zone
      end
    end

    def hint_at(spot)
      notes_at(spot).find { |hint| %w[control note locked].exclude?(hint[:kind]) }&.slice(:kind, :value)
    end

    def with_limit(hint, code)
      limit = TurnLimits.for(code) if hint[:kind] == "turn"
      limit ? hint.merge(limit:) : hint
    end

    def control_at(spot)
      note = notes_at(spot).find { |hint| hint[:kind] == "control" }
      { source: note[:value], until: note[:until] } if note
    end

    def note_texts(spot)
      notes_at(spot).select { |hint| hint[:kind] == "note" }.filter_map { |note| text(note[:value]) }.uniq.presence
    end

    def notes_at(spot) = @hints.to_a.select { |hint| hint.values_at(:controller, :location, :sequence) == spot }

    def mask(prompt)
      prompt = with_battle_shields(prompt) if prompt[:hint] == ATTACK_TARGET_HINT
      shown = prompt.to_h do |key, value|
        [ key, PROMPT_LISTS.include?(key) ? value.map { |card| with_text(shown_card(card)) } : value ]
      end
      shown[:options_text] = shown[:options].map { |option| text(option) } if shown[:type].to_s == "select_option"
      shown[:hint_text] = text(shown[:hint]) if shown[:hint]
      with_text(shown)
    end

    def with_battle_shields(prompt)
      cards = prompt[:cards].map do |card|
        card[:position].anybits?(FACE_DOWN) ? card : card.merge(@engine.battle_shields(card[:controller], card[:sequence]))
      end
      prompt.merge(cards:)
    end

    def shown_card(card)
      return card.merge(code: 0) if hidden?(card)
      return card unless card[:location] == Query::EXTRA

      materials = Materials.for(card[:code])
      materials ? card.merge(materials:) : card
    end

    def with_text(item)
      item[:description] ? item.merge(text: text(item[:description])) : item
    end

    def text(description)
      return "Usar o Saque do Destino?" if description == Engine::DESTINY_DRAW_QUESTION

      code = description >> 20
      return LastingEffects::TEXTS[description] if code.zero?

      phrase = Engine.cards.strings(code)[description & 0xFFFFF].presence
      Portuguese.phrase(phrase) if phrase
    end

    def hidden?(card)
      return false if card[:controller] == @viewer || card[:location].anybits?(Query::OVERLAY)
      return true if [ Query::DECK, Query::HAND, Query::EXTRA ].include?(card[:location])

      card[:position].to_i.anybits?(FACE_DOWN)
    end
  end
end
