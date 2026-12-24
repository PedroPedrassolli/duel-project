module Lessons
  class Move
    class NotOffered < StandardError; end
    COMMANDS = { "invocar" => [ "summon", :summonable ], "invocar_especial" => [ "spsummon", :spsummonable ],
                 "baixar_monstro" => [ "mset", :msetable ], "baixar" => [ "sset", :ssetable ], "ativar" => [ "activate", :activatable ],
                 "mudar_posicao" => [ "reposition", :repositionable ], "atacar" => [ "attack", :attackable ] }.freeze
    PHASES = { "batalha" => "battle", "principal2" => "main2", "fim" => "end" }.freeze
    POSITIONS = { "ataque" => 0x1, "defesa" => 0x4 }.freeze

    def initialize(play, codes)
      @verb, @value = play.first
      @codes = codes
    end

    def choice(prompt)
      case @verb
      when "fase" then { command: PHASES.fetch(@value) }
      when "posicao" then { position: POSITIONS.fetch(@value) }
      when "responder" then { yes: @value == "sim" }
      when "passar", "pronto" then { index: -1 }
      when "escolher" then pick(prompt)
      else command(prompt)
      end
    end

    private

    def command(prompt)
      return { index: index(prompt[:chains], @value) } if prompt[:type] == :select_chain

      name, list = COMMANDS.fetch(@verb)
      { command: name, index: index(prompt.fetch(list), @value) }
    end

    def pick(prompt)
      return { index: index(prompt[:selectable], Array(@value).first) } if prompt[:type] == :select_unselect_card

      left = prompt[:cards].each_with_index.to_a
      indexes = Array(@value).map do |name|
        found = left.find { |card, _index| card[:code] == @codes.fetch(name) } || raise(NotOffered, "#{name} não está na pergunta #{prompt[:type]}")
        left.delete(found).last
      end
      { indexes: }
    end

    def index(cards, name)
      cards.index { |card| card[:code] == @codes.fetch(name) } || raise(NotOffered, "#{name} não está na lista")
    end
  end
end
