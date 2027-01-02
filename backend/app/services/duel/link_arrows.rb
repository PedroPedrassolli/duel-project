module Duel
  module LinkArrows
    STEPS = { 0x40 => [ -1, 1 ], 0x80 => [ 0, 1 ], 0x100 => [ 1, 1 ], 0x8 => [ -1, 0 ], 0x20 => [ 1, 0 ],
              0x1 => [ -1, -1 ], 0x2 => [ 0, -1 ], 0x4 => [ 1, -1 ] }.freeze
    COLUMNS = 5
    MAIN_ROW = 0
    EXTRA_ROW = 1
    RIVAL_ROW = 2
    EXTRA_COLUMNS = { 5 => 1, 6 => 3 }.freeze
    EXTRA_ZONES = EXTRA_COLUMNS.invert.freeze

    module_function

    def zones(team, sequence, arrows)
      column = EXTRA_COLUMNS.fetch(sequence, sequence)
      row = extra?(sequence) ? EXTRA_ROW : MAIN_ROW
      STEPS.filter_map { |bit, (right, up)| zone_at(team, column + right, row + up) if arrows.anybits?(bit) }
    end

    def extra?(sequence) = sequence >= COLUMNS

    def same_place((team, sequence)) = ([ 1 - team, EXTRA_COLUMNS.keys.sum - sequence ] if extra?(sequence))

    def zone_at(team, column, row)
      return unless column.between?(0, COLUMNS - 1)

      case row
      when MAIN_ROW then [ team, column ]
      when EXTRA_ROW then EXTRA_ZONES[column]&.then { |sequence| [ team, sequence ] }
      when RIVAL_ROW then [ 1 - team, COLUMNS - 1 - column ]
      end
    end
  end
end
