require "digest"
require "zlib"

module GameData
  module Pictures
    NEW = 1_000_000_000
    REDONE = 200_000_000
    PRINT = 400_000_000
    PRINTS = 100_000_000
    LAST_PASSCODE = 99_999_999
    YGOPRODECK = "https://images.ygoprodeck.com/images/cards".freeze
    YUGIPEDIA = "https://img.yugipedia.com".freeze

    module_function

    def code(source)
      return PRINT + (Zlib.crc32(source) % PRINTS) if source.is_a?(String)

      source > LAST_PASSCODE ? REDONE + source : source
    end

    def url(source)
      return "#{YGOPRODECK}/#{source}.jpg" if source.is_a?(Integer)
      return source if source.start_with?("https://")

      hash = Digest::MD5.hexdigest(source)
      "#{YUGIPEDIA}/#{hash[0]}/#{hash[0, 2]}/#{source}"
    end
  end
end
