module Economy
  module ChallengePrizes
    DP = { "facil" => 200, "media" => 500, "dificil" => 1_500 }.freeze
    EASY = [ 1, 3, 8, 27, 31, 101, 102, 234 ].freeze
    HARD = [ 4, 6, 7, 9, 10, 11, 13, 14, 15, 16, 17, 20, 22, 23, 24, 26, 33, 35, 36, 37, 39, *40..54, 58, 59, 61, 62, 93, 94, 104,
             201, 203, 204, 208, 212, 214, 215, 220, 224, 227, 233, 236 ].freeze

    module_function

    def difficulty(number)
      return "facil" if EASY.include?(number)

      HARD.include?(number) ? "dificil" : "media"
    end

    def of(number) = DP.fetch(difficulty(number))

    def pay(user, numbers, match)
      lines = numbers.map { |number| { key: "challenge_prize", label: "Desafio: #{Challenges.label(number, user)}", dp: of(number) } }
      Ledger.post!(user, lines.sum { |line| line[:dp] }, reason: "challenge", key: "desafios:#{match.id}", ref: match) if lines.any?
      lines
    end
  end
end
