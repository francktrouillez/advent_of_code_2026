require_relative "../helpers/Solution"

module Day04
  class Solution < ::Solution


    def generate_output_1
      total_instructions(barcodes: input)
    end

    def generate_output_2
      minimum_instruction_size(barcode: input.join.split(""))
    end

    private

      def total_instructions(barcodes:)
        barcodes.sum { |barcode_string| minimum_instruction_size(barcode: barcode_string.split("")) }
      end

      # The idea is to split the colors into piles, where each pile corresponds to index % size
      # We just check for each potential size if the colors at the generated positions are similar
      # If they are, good job
      # Else, we need a higher size
      def minimum_instruction_size(barcode:)
        return 1 if barcode.all?("?")

        (1..barcode.size).each do |size|
          piles = barcode.each_with_object(Array.new(size, [])).with_index do |(color, result), index|
            result[index % size] += [color]
          end
          return size if piles.all? { |candidates| similar?(colors: candidates)}
        end
      end

      # Checks that all the colors are equal (considering "?" is always ok)
      def similar?(colors:)
        Set.new(colors).delete("?").size <= 1
      end
  end
end

