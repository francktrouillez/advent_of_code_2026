require_relative "../helpers/Solution"

module Day02
  class Solution < ::Solution

    def generate_output_1
      total_distance(program: input.first)
    end

    def generate_output_2
      total_distance(program: optimized_program(program: input.first))
    end

    private

      COLORS="roygbv"
      COLORS_TO_INDEXES = COLORS.split("").map.with_index { |color, index| [color, index]}.to_h
      INDEXES_TO_COLORS = COLORS_TO_INDEXES.to_h { |color, index| [index, color] }

      private_constant :COLORS, :COLORS_TO_INDEXES, :INDEXES_TO_COLORS

      def optimized_program(program:)
        zeros, rest = convert_to_indexes(program:).partition(&:zero?)
        (zeros + rest.sort.reverse).map { |index| INDEXES_TO_COLORS[index] }.reduce(&:+)
      end

      def total_distance(program:)
        convert_to_indexes(program:).each_with_object({total: 0, from: 0}) { |index, result| result[:total] += distance_to(from: result[:from], to: index); result[:from] = index }[:total]
      end

      def convert_to_indexes(program:)
        program.split("").map { |color| COLORS_TO_INDEXES[color] }
      end

      def distance_to(from:, to:)
        result = to - from.to_i
        result += COLORS.length if to <= from.to_i
        result
      end
  end
end

