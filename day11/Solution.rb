require_relative "../helpers/Solution"

module Day11
  class Solution < ::Solution
    def generate_output_1
      run_program(instructions: parse_input(input:), acc: 2026)
    end

    def generate_output_2
      reversed_instructions = parse_input(input:, reversed: true)
      run_reverse_program(instructions: reversed_instructions, acc: 2026)
    end

    private

      def parse_input(input:, reversed: false)
        (reversed ? input.reverse : input).map do |line|
          reversed ? parse_reversed_instruction(line:) : parse_instruction(line:)
        end
      end

      def parse_instruction(line:)
        case line
        when /acc \= acc \+/
          value = line.match(/acc \= acc \+ ([\-0-9]+)/)[1].to_i
          condition = parse_condition(line:) if line.match?(/ if /)
          if condition
            ->(acc) { condition.call(acc) ? acc + value : acc }
          else
            ->(acc) { acc + value }
          end
        when /acc \= [\-0-9]+ \-/
          value = line.match(/acc \= ([\-0-9]+) \- acc/)[1].to_i
          condition = parse_condition(line:) if line.match?(/ if /)
          if condition
            ->(acc) { condition.call(acc) ? value - acc : acc }
          else
            ->(acc) { value - acc }
          end
        end
      end

      def parse_reversed_instruction(line:)
        condition = parse_condition(line:) if line.match?(/ if /)
        condition_value = line.match(/ if .*$/).to_s.match(/[\-0-9]+/)&.to_s&.to_i
        case line
        when /acc \= acc \+/
          value = line.match(/acc \= acc \+ ([\-0-9]+)/)[1].to_i
          { condition:, condition_value:, operation: ->(acc) { acc - value }}
        when /acc \= [\-0-9]+ \-/
          value = line.match(/acc \= ([\-0-9]+) \- acc/)[1].to_i
          condition = parse_condition(line:) if line.match?(/ if /)
          { condition:, condition_value:, operation: ->(acc) { value - acc }}
        end
      end

      def parse_condition(line:)
        condition = line.match(/if (.*)/)[1].to_s
        left, operator, right = condition.split(" ")
        value_left = left == "acc" ? nil : left.to_i
        value_right = right == "acc" ? nil : right.to_i
        if operator == ">"
          ->(acc) { (value_left || acc) > (value_right || acc) }
        else
          ->(acc) { (value_left || acc) < (value_right || acc) }
        end
      end

      def run_program(instructions:, acc:)
        instructions.reduce(acc) do |acc, instruction|
          instruction.call(acc)
        end
      end

      def run_reverse_program(instructions:, acc:)
        bounds = [[acc, acc]]
        instructions.each do |instruction|
          bounds = apply_instruction_for_reverse(instruction:, bounds:)
        end
        bounds.sum { |bound| bound.last - bound.first + 1 }
      end

      def apply_instruction_for_reverse(instruction:, bounds:)
        merged_bounds(bounds:
          bounds.flat_map do |limits|
            new_bounds = []
            low, high = limits
            condition, condition_value, operation = instruction.values_at(:condition, :condition_value, :operation)
            new_low, new_high = [operation.call(low), operation.call(high)].sort
            if condition
              new_bounds.append(restrict_bounds(low:, high:, condition: ->(acc) { !condition.call(acc) }, condition_value:))
            else
              new_bounds.append([new_low, new_high])
              next new_bounds
            end
            new_bounds.append(restrict_bounds(low: new_low, high: new_high, condition:, condition_value:))
            new_bounds.compact
          end
        )
      end

      def restrict_bounds(low:, high:, condition:, condition_value:)
        condition_on_low = condition.call(low)
        condition_on_high = condition.call(high)
        if !condition_on_low && !condition_on_high
          nil
        elsif condition_on_low && condition_on_high
          [low, high]
        elsif condition_on_low && !condition_on_high
          new_value = condition.call(condition_value) ? condition_value : condition_value - 1
          [low, new_value]
        elsif !condition_on_low && condition_on_high
          new_value =  condition.call(condition_value) ? condition_value : condition_value + 1
          [new_value, high]
        end
      end

      def merged_bounds(bounds:)
        return [] if bounds.empty?

        bounds = bounds.sort_by(&:first)
        previous = bounds.shift
        new_bounds = [previous]
        bounds.each do |bound|
          _, previous_high = previous
          current_low, current_high = bound
          if current_low <= previous_high + 1
            previous[1] = [previous_high, current_high].max
          else
            new_bounds.append(bound)
            previous = bound
          end
        end
        new_bounds
      end
  end
end

