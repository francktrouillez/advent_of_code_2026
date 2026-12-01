require_relative "../helpers/Solution"

module Day01
  class Solution < ::Solution
    def generate_output_1
      input.group_by(&:itself).transform_values(&:count).sort_by(&:last)[-3...].map(&:first).map(&:to_i).reduce(&:*)
    end

    def generate_output_2
      input.group_by(&:itself).transform_values(&:count).sort_by(&:last)[...3].map(&:first).map(&:to_i).reduce(&:*)
    end
  end
end

