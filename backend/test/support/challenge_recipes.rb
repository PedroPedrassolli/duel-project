module ChallengeRecipes
  EXODIA = [ "Exodia the Forbidden One", *%w[Right Left].product(%w[Arm Leg]).map { |side, limb| "#{side} #{limb} of the Forbidden One" } ].freeze
  BOARD = [ "Destiny Board", *%w[I N A L].map { |letter| "Spirit Message \"#{letter}\"" } ].freeze
  UNION = [ "X-Head Cannon", "Y-Dragon Head", "Z-Metal Tank" ].freeze
  GATE = [ "Sanga of the Thunder", "Kazejin", "Suijin" ].freeze
  MAGNETS = %w[Alpha Beta Gamma].map { |name| "#{name} The Magnet Warrior" }.freeze
  TRAPS = [ "Solemn Wishes", "Gravity Bind", "Spirit Barrier" ].freeze
  SPELLS = [ "Messenger of Peace", "Level Limit - Area B", "Frontline Base" ].freeze
  FIENDS = [ "La Jinn the Mystical Genie of the Lamp", "Giant Orc", "Archfiend Soldier" ].freeze
  URIA, HAMON, RAVIEL = Economy::Challenges::SACRED_BEASTS

  ALL = {
    35 => { hand: EXODIA },
    36 => { hand: [ "Final Countdown" ], turns: 24 },
    37 => { hand: BOARD, turns: 14 },
    39 => { hand: [ "Yata-Garasu" ], attack: true, turns: 9 },
    40 => { field: UNION, extra: [ "XYZ-Dragon Cannon" ] },
    41 => { field: [ "V-Tiger Jet", "W-Wing Catapult", *UNION ], extra: [ "VW-Tiger Catapult", "XYZ-Dragon Cannon", "VWXYZ-Dragon Catapult Cannon" ] },
    42 => { hand: [ URIA ], spells: TRAPS },
    43 => { hand: [ HAMON ], spells: SPELLS },
    44 => { hand: [ RAVIEL ], field: FIENDS },
    45 => { hand: [ URIA, RAVIEL ], spells: TRAPS, field: FIENDS },
    46 => { hand: [ "Ojama Delta Hurricane!!" ], field: [ "Ojama Green", "Ojama Yellow", "Ojama Black" ], rival: [ "Giant Orc" ] },
    47 => { hand: [ "Huge Revolution" ], field: [ "Oppressed People", "United Resistance", "People Running About" ], turns: 3 },
    48 => { hand: [ "Cocoon of Evolution", "Perfectly Ultimate Great Moth" ], field: [ "Petit Moth" ], turns: 14 },
    49 => { hand: [ "Gate Guardian" ], field: GATE },
    50 => { hand: [ "Valkyrion the Magna Warrior", *MAGNETS ] },
    51 => { hand: [ "Dark Sage" ], field: [ "Dark Magician", "Time Wizard" ], turns: 9 },
    52 => { hand: [ *Economy::Challenges::DARK_SCORPIONS, "Mustering of the Dark Scorpions" ] },
    53 => { hand: [ *Economy::Challenges::DARK_SCORPIONS, "Mustering of the Dark Scorpions" ] },
    54 => { hand: [ "Skull Servant" ], lp: 300, attack: true, turns: 3 }
  }.freeze

  def self.cards(recipe) = recipe.values_at(:hand, :field, :spells, :extra).flatten.compact
end
