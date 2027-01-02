class RivalDuel
  Result = Data.define(:winner, :turns)
  MAX_TURNS = 80
  TRIES = 50
  SEATS = Array.new(2) { Matches::ChainRules::Seat.new(chain_mode: "auto", bot: true) }.freeze

  def self.codes(cards) = cards.flat_map { |name, copies| [ PoolCards.code(name) ] * copies }
  def self.deck(owner) = { main: codes(owner.main), extra: codes(owner.extra), destiny: [] }

  def initialize(seed, decks:, skills:, rehearses: [ false, false ])
    random = Random.new(seed)
    @decks = decks.map { |deck| deck.merge(main: deck[:main].shuffle(random:)) }
    codes = @decks.flat_map { |deck| deck[:main] + deck[:extra] }
    @session = Duel::Session.new(id: "rival-#{seed}", seed: Array.new(4) { random.rand(2**63) }, decks: @decks, destiny_draw: false,
                                 pendulum: Duel::Engine.pendulum?(codes), links: Duel::Engine.links?(codes))
    @bots = [ 0, 1 ].map { |team| bot(team, skills[team], rehearses[team], Random.new(seed + team)) }
    @turn = 0
    @events = []
  end

  def play
    messages = @session.start
    until (win = messages.find { |message| message.type == Duel::MessageParser::WIN }) || @turn > MAX_TURNS
      follow(messages)
      messages = answer(ask(messages))
    end
    Result.new(winner: win && Duel::MessageParser.win(win)[:player], turns: @turn)
  end

  private

  def bot(team, skill, rehearses, random)
    options = { team:, skill:, random:, codes: @decks[team].values_at(:main, :extra).flatten }
    rehearses ? Bots::Planner.new(session: @session, **options) : Bots::Player.new(**options)
  end

  def follow(messages)
    messages.each do |message|
      case message.type
      when Duel::MessageParser::NEW_TURN
        @turn += 1
        @turn_team = message.payload.getbyte(0)
      when Duel::MessageParser::NEW_PHASE then @phase = phase(message.payload.unpack1("S<"))
      end
    end
    @events = (@events + Duel::Events.from(messages).reject { |event| Matches::Game::UNSEEN_EVENTS.include?(event[:type]) }).last(Matches::Game::MAX_EVENTS)
  end

  def phase(bits) = bits.anybits?(Duel::View::BATTLE) ? "battle" : Duel::View::PHASES[bits]

  def ask(messages)
    prompt = Duel::MessageParser.prompt(messages.last)
    prompt.merge({ hint: Duel::MessageParser.select_hint(messages, prompt) }.compact)
  end

  def answer(prompt)
    automatic = Matches::ChainRules.new(SEATS, []).answer(prompt)
    return @session.respond(automatic) if automatic

    team = prompt[:player]
    view = @session.with_engine { |engine| Bots::Glance.view(engine, team, turn: @turn, turn_team: @turn_team, phase: @phase, prompt:, events: @events) }
    choice = @bots[team].choose(view)
    TRIES.times do
      return @session.respond(Duel::ResponseEncoder.encode(prompt[:type], choice))
    rescue Duel::ResponseEncoder::InvalidChoice, Duel::Session::InvalidResponse
      choice = @bots[team].guess(view[:prompt])
    end
    raise "nenhuma resposta valeu para #{prompt[:type]}"
  end
end
