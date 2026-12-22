module Duel
  class Declarable
    OPERATOR = 0x40000000
    BINARY = { 0x0 => :+, 0x1 => :-, 0x2 => :*, 0x3 => :/, 0x8 => :&, 0x9 => :|, 0x11 => :^, 0x12 => :<<, 0x13 => :>> }.freeze
    BOTH = 0x4
    EITHER = 0x5
    NEGATE = 0x6
    DENY = 0x7
    FLIP_BITS = 0x10
    WITH_ALIASES = 0x14
    WITH_TOKENS = 0x15
    IS = { 0x102 => :type, 0x103 => :race, 0x104 => :attribute }.freeze
    IS_CODE = 0x100
    IS_SET = 0x101
    VALUE = { 0x105 => :code, 0x107 => :type, 0x108 => :race, 0x109 => :attribute }.freeze
    TOKEN = 0x4001

    def initialize(opcodes)
      @opcodes = opcodes
    end

    def allows?(card)
      return false unless card

      stack = []
      flags = []
      @opcodes.each do |opcode|
        next stack.push(opcode) unless opcode >> 32 & OPERATOR == OPERATOR

        apply(opcode >> 32 & ~OPERATOR, card, stack, flags)
      end
      stack.size == 1 && truthy?(stack.first) && plain?(card, flags)
    end

    private

    def apply(operator, card, stack, flags)
      if BINARY[operator] then binary(stack) { |left, right| left.public_send(BINARY[operator], right) }
      elsif operator == BOTH then binary(stack) { |left, right| number(truthy?(left) && truthy?(right)) }
      elsif operator == EITHER then binary(stack) { |left, right| number(truthy?(left) || truthy?(right)) }
      elsif VALUE[operator] then stack.push(card.public_send(VALUE[operator]))
      elsif [ WITH_ALIASES, WITH_TOKENS ].include?(operator) then flags << operator
      else stack.push(unary(operator, stack.pop, card))
      end
    end

    def binary(stack)
      right = stack.pop
      stack.push(yield(stack.pop, right))
    end

    def unary(operator, value, card)
      case operator
      when NEGATE then -value
      when DENY then number(!truthy?(value))
      when FLIP_BITS then ~value
      when IS_CODE then number(card.code == value)
      when IS_SET then number(card.setcodes.any? { |setcode| setcode & 0xfff == value & 0xfff && setcode & value & 0xf000 == value & 0xf000 })
      else card.public_send(IS.fetch(operator)) & value
      end
    end

    def plain?(card, flags)
      (flags.include?(WITH_ALIASES) || card.alias_code.zero?) && (flags.include?(WITH_TOKENS) || card.type & TOKEN != TOKEN)
    end

    def truthy?(value) = !value.zero?
    def number(condition) = condition ? 1 : 0
  end
end
