module Duel
  module Arena
    class Unavailable < StandardError; end
    SIZE = 256.megabytes

    module_function

    def open
      raise Unavailable, "a memória do ensaio não abriu" unless Native.arena_open(SIZE) == 1

      begin
        Thread.current[:duel_arena] = true
        yield
      ensure
        close
      end
    end

    def open? = Thread.current[:duel_arena] == true

    def save = Native.arena_save

    def rewind = Native.arena_rewind

    def close
      Thread.current[:duel_arena] = nil
      Native.arena_close
    end
  end
end
