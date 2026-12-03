require_relative "../helpers/Solution"

module Day03
  class Solution < ::Solution
    def generate_output_1
      total_number_of_squares(map: convert_to_map(input:))
    end

    def generate_output_2
      total_number_of_squares(map: convert_to_map(input:), allow_rotation: true)
    end

    private

      def convert_to_map(input:)
        input.map { |row| row.split("") }
      end

      def total_number_of_squares(map:, allow_rotation: false)
        total_size = map.length
        total_size.times.map { |size| number_of_squares(size:, map:, allow_rotation:) }.reduce(&:+)
      end

      def number_of_squares(size:, map:, allow_rotation:)
        return 0 if size == 0

        total_size = map.length
        result = 0
        (total_size - size).times do |x|
          (total_size - size).times do |y|
            result += number_of_squares_in_pattern(size:, map:, x:, y:, allow_rotation:)
          end
        end
        result
      end

      def number_of_squares_in_pattern(size:, map:, x:, y:, allow_rotation:)
        return 0 if size == 0

        result = 0
        (allow_rotation ? size : 1).times do |offset|
          if map[y][x + offset] == "#" &&
            map[y + size - offset][x] == "#" &&
            map[y + offset][x + size] == "#" &&
            map[y + size][x + size - offset] == "#"
            result += 1
          end
        end
        result
      end
  end
end
