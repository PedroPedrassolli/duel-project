module ChallengeRecipes
  EXODIA = [ "Exodia the Forbidden One", *%w[Right Left].product(%w[Arm Leg]).map { |side, limb| "#{side} #{limb} of the Forbidden One" } ].freeze
  BOARD = [ "Destiny Board", *%w[I N A L].map { |letter| "Spirit Message \"#{letter}\"" } ].freeze
  UNION = [ "X-Head Cannon", "Y-Dragon Head", "Z-Metal Tank" ].freeze
  GATE = [ "Sanga of the Thunder", "Kazejin", "Suijin" ].freeze
  MAGNETS = %w[Alpha Beta Gamma].map { |name| "#{name} The Magnet Warrior" }.freeze
  TRAPS = [ "Solemn Wishes", "Gravity Bind", "Spirit Barrier" ].freeze
  SPELLS = [ "Messenger of Peace", "Level Limit - Area B", "Frontline Base" ].freeze
  FIENDS = [ "La Jinn the Mystical Genie of the Lamp", "Giant Orc", "Archfiend Soldier" ].freeze
  CYBERSES = [ "Backup Secretary", "Lady Debug", "RAM Clouder", "Dual Assembwurm" ].freeze
  LINKS = { field: [ "Dark Blade", "Lady Debug", "RAM Clouder", "Gemini Elf", "Luster Dragon" ], extra: [ "Link Spider", "Link Spider", "Link Spider", "Proxy Dragon", "Decode Talker" ] }.freeze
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
    54 => { hand: [ "Skull Servant" ], lp: 300, attack: true, turns: 3 },
    213 => { field: [ "Junk Synchron", "Cyber Dragon" ], extra: [ "Stardust Dragon" ] },
    214 => { field: [ "Formula Synchron", "Stardust Dragon" ], extra: [ "Shooting Star Dragon" ] },
    215 => { field: [ "Junk Synchron", "Cyber Dragon", "Rose, Warrior of Revenge", "Summoner Monk" ], extra: [ "Stardust Dragon", "Red Dragon Archfiend" ] },
    216 => { hand: [ "Closed Forest", "Earthbound Immortal Ccapac Apu" ], field: FIENDS.first(2) },
    218 => { field: FIENDS.first(2), extra: [ "Number 39: Utopia" ] },
    219 => { field: FIENDS.first(2), extra: [ "Number 39: Utopia", "Number C39: Utopia Ray" ] },
    220 => { field: [ *FIENDS.first(2), "Junk Synchron", "Dark Resonator" ], extra: [ "Number 39: Utopia", "Number C39: Utopia Ray", "Number 17: Leviathan Dragon" ] },
    221 => { hand: [ "Galaxy-Eyes Photon Dragon" ], field: [ "Cyber Dragon", "Blue-Eyes White Dragon" ] },
    222 => { hand: [ "Odd-Eyes Pendulum Dragon" ], field: FIENDS.first(2) },
    224 => { field: [ *FIENDS, "Junk Synchron" ], extra: [ "Dark Rebellion Xyz Dragon", "Clear Wing Synchro Dragon" ] },
    227 => LINKS,
    228 => LINKS,
    229 => { field: [ "Dark Blade", "Lady Debug", "Gemini Elf", "RAM Clouder" ], extra: [ "Brute Enforcer", "Link Spider", "Link Spider" ] },
    230 => { field: CYBERSES, extra: [ "Borreload Dragon" ] },
    231 => { field: CYBERSES.first(3), extra: [ "Decode Talker" ] },
    232 => { field: CYBERSES, extra: [ "Borreload Dragon" ] },
    233 => { hand: [ "ROM Cloudia", "RAM Clouder" ], field: CYBERSES.first(2), extra: [ "Code Talker", "Decode Talker", "Accesscode Talker" ], turns: 3 }
  }.freeze

  def self.cards(recipe) = recipe.values_at(:hand, :field, :spells, :extra).flatten.compact
end
