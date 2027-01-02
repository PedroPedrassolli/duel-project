class GoalPuzzle < DuelPuzzle
  PLACES = { hand: [ 0, Duel::Query::HAND, FACE_DOWN_DEFENSE ], extra: [ 0, Duel::Query::EXTRA, FACE_DOWN_DEFENSE ],
             field: [ 0, Duel::Query::MONSTERS, FACE_UP_ATTACK ], spells: [ 0, Duel::Query::SPELLS, FACE_UP_ATTACK ],
             rival: [ 1, Duel::Query::MONSTERS, FACE_UP_ATTACK ] }.freeze
  COMMANDS = { "spsummon" => :spsummonable, "activate" => :activatable, "summon" => :summonable, "sset" => :ssetable }.freeze

  def self.code(name) = PoolCards.row(PoolCards.pool.fetch(name))[:engine_code]

  attr_reader :win

  def initialize(recipe, luck: 1)
    random = Random.new(luck)
    @recipe = recipe
    @wanted = ChallengeRecipes.cards(recipe).to_set { |name| GoalPuzzle.code(name) }
    @stats = Duel::Stats.new(starting_lp: recipe.fetch(:lp, 8000))
    cards = PLACES.flat_map do |place, (team, location, position)|
      recipe[place].to_a.each_with_index.map { |name, index| [ team, GoalPuzzle.code(name), location, index, position ] }
    end
    super(cards, starting_lp: recipe.fetch(:lp, 8000), seed: Array.new(4) { random.rand(2**63) }, links: Duel::Engine.links?(@wanted))
  end

  def advance
    super.tap do |messages|
      @stats.update(messages)
      messages.each { |message| @win = Duel::MessageParser.win(message) if message.type == Duel::MessageParser::WIN }
      throw :over if @win
    end
  end

  def play
    start
    @turn = 1
    catch(:over) do
      while @turn <= @recipe.fetch(:turns, 1)
        prompt = next_prompt
        choice = answer(prompt)
        @turn += 1 if choice[:command] == "end"
        choose(prompt, choice)
      end
    end
    @stats.team(0)
  end

  private

  def answer(prompt)
    case prompt[:type]
    when :select_idlecmd then prompt[:player].zero? ? main_phase(prompt) : { command: "end" }
    when :select_battlecmd then prompt[:attackable].any? ? { command: "attack", index: 0 } : { command: "end" }
    when :select_chain then { index: wanted_index(prompt[:chains]) || (prompt[:forced] ? 0 : -1) }
    when :select_effectyn, :select_yesno then { yes: true }
    when :select_unselect_card then { index: prompt[:selectable].any? ? 0 : -1 }
    when :select_position then { position: Duel::ResponseEncoder::POSITIONS.find { |position| prompt[:positions].anybits?(position) } }
    when :select_option then { index: 0 }
    else { indexes: picks(prompt) }
    end
  end

  def main_phase(prompt)
    COMMANDS.each do |command, list|
      index = wanted_index(prompt[list])
      return { command:, index: } if index
    end
    { command: @recipe[:attack] && prompt[:to_bp] ? "battle" : "end" }
  end

  def picks(prompt)
    wanted, others = prompt[:cards].each_index.partition { |index| @wanted.include?(prompt[:cards][index][:code]) }
    (others + wanted).first(others.any? ? prompt[:min] : prompt[:max])
  end

  def wanted_index(cards) = cards.index { |card| @wanted.include?(card[:code]) }
end
