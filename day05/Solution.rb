require_relative "../helpers/Solution"

module Day05
  class Solution < ::Solution
    def generate_output_1
      numbers(
        buttons: microwave_buttons(buttons: input.first.split(" ")),
        max_presses: 3
      ).sum
    end

    def generate_output_2
      numbers(
        buttons: microwave_buttons(buttons: input.first.split(" "), max_display: 10_000),
        max_presses: nil
      ).sum
    end

    private

      def microwave_buttons(buttons:, max_display: nil)
        buttons.to_h { |button| [button, lambda_from_button(button:, max_display:)] }
      end

      def lambda_from_button(button:, max_display:)
        case button
        when /\[[0-9]+\]/
          value = button.match(/[0-9]+/).to_s.to_i
          ->(current) { limit_display(previous: current, max_display:, proposed: current * 10 + value) }
        when /\[\*[0-9]+\]/
          value = button.match(/[0-9]+/).to_s.to_i
          ->(current) { limit_display(previous: current, max_display:, proposed: current * value) }
        when /\[\/[0-9]+\]/
          value = button.match(/[0-9]+/).to_s.to_i
          ->(current) { limit_display(previous: current, max_display:, proposed: current / value) }
        when /\[[0-9]+\-\>[0-9]+\]/
          from, to = button.scan(/[0-9]+/)
          ->(current) { limit_display(previous: current, max_display:, proposed: current.to_s.gsub(from, to).to_i) }
        when /\[oct\]/
          ->(current) { limit_display(previous: current, max_display:, proposed: current.to_s(8).to_i) }
        when /\[bksp\]/
          ->(current) { limit_display(previous: current, max_display:, proposed: current / 10) }
        end
      end

      def limit_display(proposed:, previous:, max_display:)
        max_display.nil? || proposed < max_display ? proposed : previous
      end

      def numbers(buttons:, max_presses: nil)
        values = Set.new([]).add(0)
        number_of_presses = 1
        loop do
          new_values = values.each_with_object(Set.new([])) { |value, object| object.merge(values_from_press(buttons:, display: value)) }

          return new_values.to_a if new_values.merge(values).size == values.size || !max_presses.nil? && number_of_presses >= max_presses

          number_of_presses += 1
          values.merge(new_values)
        end
      end

      def values_from_press(buttons:, display:)
        buttons.keys.reduce(Set.new([])) do |acc, press|
          acc.add(buttons[press].call(display))
        end
      end
  end
end

