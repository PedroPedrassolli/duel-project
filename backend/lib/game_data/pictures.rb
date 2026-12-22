require "digest"

module GameData
  module Pictures
    NEW = 1_000_000_000
    REDONE = 200_000_000
    LAST_PASSCODE = 99_999_999
    YGOPRODECK = "https://images.ygoprodeck.com/images/cards".freeze
    YUGIPEDIA = "https://img.yugipedia.com".freeze

    module_function

    def code(source) = source > LAST_PASSCODE ? REDONE + source : source

    def url(source)
      return "#{YGOPRODECK}/#{source}.jpg" if source.is_a?(Integer)

      hash = Digest::MD5.hexdigest(source)
      "#{YUGIPEDIA}/#{hash[0]}/#{hash[0, 2]}/#{source}"
    end
  end
end
