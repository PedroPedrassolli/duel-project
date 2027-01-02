class GamePuzzle < DuelPuzzle
  HUMAN = Matches::ChainRules::Seat.new(chain_mode: "auto", self_chain: false, choose_order: false, bot: false)

  attr_reader :links, :chain_log

  def initialize(cards, seats: { 0 => HUMAN, 1 => HUMAN }, **options)
    super(cards, **options)
    @seats = seats
    @links = []
    @chain_log = []
  end

  def next_prompt
    @messages = []
    loop do
      batch = advance
      @messages.concat(batch)
      Duel::Events.from(batch).each { |event| follow(event) }
      prompt = batch.filter_map { |message| Duel::MessageParser.prompt(message) }.last
      prompt = Matches::ZoneChoice.advise(self, prompt, batch)
      automatic = Matches::ChainRules.new(@seats, @links).answer(prompt)
      return prompt unless automatic

      respond(automatic)
    end
  end

  def activated = @chain_log.select { |event| event[:type] == "chain" }.pluck(:code)
  def resolved = @chain_log.select { |event| event[:type] == "chain_solved" }.pluck(:code)
  def negated = @chain_log.select { |event| event[:type] == "chain_negated" }.pluck(:code)
  def lp(team) = query_field[team][:lp]

  private

  def follow(event)
    case event[:type]
    when "chain"
      @links << event
      @chain_log << event
    when "chain_negated" then @chain_log << { type: "chain_negated", code: link_code(event[:link]) }
    when "chain_solved"
      @chain_log << { type: "chain_solved", code: link_code(event[:link]) }
      @links = @links.reject { |link| link[:link] == event[:link] }
    when "chain_end" then @links = []
    end
  end

  def link_code(number) = @links.find { |link| link[:link] == number }&.dig(:code)
end
