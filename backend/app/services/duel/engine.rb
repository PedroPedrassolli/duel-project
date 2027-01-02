module Duel
  class Engine
    class Error < StandardError; end
    MODE_MR1 = 853_760
    PENDULUM_CORNERS = 0x800
    EXTRA_ZONES = 0x2000
    FREE_EXTRA_DECK = 0x4000
    LINKS = EXTRA_ZONES | FREE_EXTRA_DECK
    STATUS_END = 0
    STATUS_CONTINUE = 2
    LOCATION_DECK = 0x01
    LOCATION_EXTRA = 0x40
    POS_FACEDOWN_DEFENSE = 0x8
    LOG_ERROR = 0
    MAX_ERRORS = 20

    GROUP_SEARCH_SCRIPT = File.binread(File.join(__dir__, "group_search.lua")).freeze
    DESTINY_DRAW_SCRIPT = File.binread(File.join(__dir__, "destiny_draw.lua")).freeze
    DESTINY_DRAW_LP = 4000
    STRANGER = 40_640_057
    REHEARSAL_SCRIPT = File.binread(File.join(__dir__, "rehearsal.lua")).freeze
    DESTINY_DRAW_QUESTION = 511_004_000 << 20

    class << self
      def cards = @cards ||= CardDatabase.default
      def scripts = @scripts ||= ScriptLibrary.default

      def without_script(codes)
        codes.reject { |code| scripts.read("c#{code}.lua") || cards.find(code)&.type.to_i.anybits?(CardDatabase::TYPE_NORMAL) }
      end

      def pendulum?(codes) = type?(codes, CardDatabase::TYPE_PENDULUM)
      def links?(codes) = type?(codes, CardDatabase::TYPE_LINK)

      def type?(codes, type) = codes.uniq.any? { |code| cards.find(code)&.type.to_i.anybits?(type) }

      def load_errors(codes)
        half = codes.size / 2
        engine = new(seed: [ 1, 2, 3, 4 ], decks: [ { main: codes.first(half) }, { main: codes.drop(half) } ], destiny_draw: false).start
        engine.advance
        errors = engine.errors
        engine.close
        errors
      end

      def finalizer(handle) = proc { Native.destroy_duel(handle) }
    end

    CARD_READER = FFI::Function.new(:void, %i[pointer uint32 pointer]) do |_payload, code, data|
      Engine.cards.fill(code, Native::CardData.new(data))
    rescue StandardError => error
      Rails.logger.error("engine: falha ao ler a carta #{code}: #{error.class}")
    end

    CARD_READER_DONE = FFI::Function.new(:void, %i[pointer pointer]) { |_payload, _data| nil }

    SCRIPT_READER = FFI::Function.new(:int, %i[pointer pointer string]) do |_payload, duel, name|
      content = Engine.scripts.read(name)
      content ? Native.load_script(duel, content, content.bytesize, name) : 0
    rescue StandardError => error
      Rails.logger.error("engine: falha ao ler o script #{name}: #{error.class}")
      0
    end

    LOG_HANDLER = FFI::Function.new(:void, %i[pointer string int]) do |_payload, text, type|
      Thread.current[:duel_engine]&.record_error(text) if type == LOG_ERROR
    end

    attr_reader :status, :errors, :deck_reversed

    def initialize(seed:, decks:, starting_lp: 8000, destiny_draw: true, pendulum: false, links: false)
      raise ArgumentError, "são 2 decks (1x1) ou 4 (Tag), não #{decks.size}" unless [ 2, 4 ].include?(decks.size)

      @seed = seed
      @decks = decks
      @flags = pendulum ? MODE_MR1 | PENDULUM_CORNERS : MODE_MR1
      @flags |= LINKS if links
      @starting_lp = starting_lp
      @destiny_draw = destiny_draw
      @errors = []
      @deck_reversed = false
    end

    def pendulum? = @flags.anybits?(PENDULUM_CORNERS)
    def monster_zones = links? ? Stats::MONSTER_ZONES + 2 : Stats::MONSTER_ZONES
    def links? = @flags.anybits?(EXTRA_ZONES)

    def start
      handle = FFI::MemoryPointer.new(:pointer)
      result = Native.create_duel(handle, options)
      raise Error, "a engine recusou o duelo (código #{result})" unless result.zero?

      @handle = handle.read_pointer
      ObjectSpace.define_finalizer(self, self.class.finalizer(@handle)) unless Arena.open?
      as_current do
        %w[constant.lua utility.lua].each { |name| load_base_script(name) }
        load_script(GROUP_SEARCH_SCRIPT, "group_search.lua")
        add_cards
        load_destiny_draw if @destiny_draw
        Native.start_duel(@handle)
      end
      self
    end

    def advance
      messages = []
      as_current do
        loop do
          @status = Native.process(@handle)
          messages.concat(take_messages)
          break unless @status == STATUS_CONTINUE
        end
      end
      @deck_reversed ^= messages.count { |message| message.type == MessageParser::REVERSE_DECK }.odd?
      messages
    end

    def respond(bytes)
      Native.set_response(@handle, bytes, bytes.bytesize)
    end

    def hide_from(team)
      as_current do
        load_script(REHEARSAL_SCRIPT, "rehearsal.lua")
        load_script("GXRehearsal.hide(#{Integer(team)})", "rehearsal_setup.lua")
      end
    end

    def finished? = @status == STATUS_END

    def query_location(team, location) = Query.cards(read_location(team, location, Query::CARD_FLAGS))
    def query_table(team, location) = Query.table(read_location(team, location, Query::TABLE_FLAGS))

    def query_field = Query.field(read_query { |length| Native.query_field(@handle, length) })

    def battle_shields(team, sequence)
      shields = as_current { Native.battle_shields(@handle, team, sequence) }
      { target_survives: shields.anybits?(1), attacker_survives: shields.anybits?(2) }.select { |_name, survives| survives }
    end

    def attack_blocker(team, sequence)
      code = as_current { Native.attack_blocker(@handle, team, sequence) }
      code unless code.zero?
    end

    def close
      return unless @handle

      ObjectSpace.undefine_finalizer(self)
      Native.destroy_duel(@handle)
      @handle = nil
    end

    def record_error(text)
      Rails.logger.warn("engine: #{text}")
      @errors << text if @errors.size < MAX_ERRORS
    end

    private

    def as_current
      Thread.current[:duel_engine] = self
      yield
    ensure
      Thread.current[:duel_engine] = nil
    end

    def options
      Native::DuelOptions.new.tap do |options|
        @seed.each_with_index { |value, index| options[:seed][index] = value }
        options[:flags] = @flags
        %i[team1 team2].each do |team|
          options[team][:starting_lp] = @starting_lp
          options[team][:starting_draw_count] = 5
          options[team][:draw_count_per_turn] = 1
        end
        options[:card_reader] = CARD_READER
        options[:script_reader] = SCRIPT_READER
        options[:log_handler] = LOG_HANDLER
        options[:card_reader_done] = CARD_READER_DONE
      end
    end

    def load_base_script(name)
      load_script(Engine.scripts.read(name) || raise(Error, "script #{name} não encontrado"), name)
    end

    def load_script(content, name)
      loaded = Native.load_script(@handle, content, content.bytesize, name)
      raise Error, "a engine não carregou #{name}" unless loaded == 1
    end

    def load_destiny_draw
      load_script(DESTINY_DRAW_SCRIPT, "destiny_draw.lua")
      sides = [ 0, 1 ].map do |team|
        lists = team_decks(team).map { |deck| "{#{deck.fetch(:destiny, []).map { |code| Integer(code) }.join(",")}}" }
        "[#{team}]={#{lists.join(",")}}"
      end
      load_script("GXDestinyDraw.setup(#{DESTINY_DRAW_LP}, {#{sides.join(",")}})", "destiny_draw_setup.lua")
    end

    def team_decks(team) = @decks.select.with_index { |_deck, index| index % 2 == team }

    def add_cards
      @decks.each_with_index do |deck, index|
        team = index % 2
        duelist = duelist_index(team, index / 2)
        deck.fetch(:main).each { |code| new_card(team, duelist, code, LOCATION_DECK) }
        deck.fetch(:extra, []).each { |code| new_card(team, duelist, code, LOCATION_EXTRA) }
      end
    end

    def duelist_index(team, position)
      team.zero? ? position : (position + 1) % (@decks.size / 2)
    end

    def new_card(team, duelist, code, location)
      info = Native::NewCardInfo.new
      info[:team] = team
      info[:duelist] = duelist
      info[:code] = code
      info[:con] = team
      info[:loc] = location
      info[:seq] = 0
      info[:pos] = POS_FACEDOWN_DEFENSE
      Native.new_card(@handle, info)
    end

    def read_location(team, location, flags)
      info = Native::QueryInfo.new
      info[:flags] = flags
      info[:con] = team
      info[:loc] = location
      read_query { |length| Native.query_location(@handle, length, info) }
    end

    def read_query
      length = FFI::MemoryPointer.new(:uint32)
      pointer = as_current { yield length }
      pointer.read_bytes(length.read_uint32)
    end

    def take_messages
      length = FFI::MemoryPointer.new(:uint32)
      pointer = Native.get_message(@handle, length)
      size = length.read_uint32
      size.zero? ? [] : MessageParser.split(pointer.read_bytes(size))
    end
  end
end
