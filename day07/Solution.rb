require "bundler/setup"

# When I figured out we had to solve a system of equations, I didn't want to
# implement gaussian elimination by hand so I decided to use z3 instead.
# It was quite straightforward from there :)
require "z3"

require_relative "../helpers/Solution"

module Day07
  class Solution < ::Solution
    def generate_output_1
      solutions = solutions(input:)
      [solutions["#{SHOVEL}_X"], solutions["#{SHOVEL}_Y"]].join(",")
    end

    def generate_output_2
      solutions = solutions(input:)
      [solutions["#{X}_X"], solutions["#{X}_Y"]].join(",")
    end

    private

      SHOVEL = "SHOVEL"
      X = "X"

      def solutions(input:)
        variables = {}
        solver = Z3::Solver.new
        input.each do |raw_instruction, object|
          equations(raw_instruction:, variables:).each do |equation|
            solver.assert(equation)
          end
        end
        raise "Unsolvable" unless solver.satisfiable?

        solver.model.to_h { |zvar, zvalue| [zvar.to_s, zvalue.to_s.to_i] }
      end

      def variable(variables:, name:)
        variables[name] ||= Z3.Real(name)
      end

      def equations(raw_instruction:, variables:)
        id = raw_instruction.match(/^[\w]+/).to_s
        if raw_instruction.match?("at")
          x, y = raw_instruction.scan(/[\-0-9]+/).map(&:to_i)
          [
            variable(variables:, name: "#{id}_X") == x,
            variable(variables:, name: "#{id}_Y") == y,
          ]
        elsif raw_instruction.match?("from")
          x, y = raw_instruction.scan(/[\-0-9]+/).map(&:to_i)
          from = raw_instruction.match(/[\w]+$/).to_s
          [
            variable(variables:, name: "#{id}_X") == x + variable(variables:, name: "#{from}_X"),
            variable(variables:, name: "#{id}_Y") == y + variable(variables:, name: "#{from}_Y")
          ]
        elsif raw_instruction.match?("between")
          from, to = raw_instruction.scan(/([\w]+) and ([\w]+)/).flatten
          [
            2 * variable(variables:, name: "#{id}_X") == variable(variables:, name: "#{from}_X") + variable(variables:, name: "#{to}_X"),
            2 * variable(variables:, name: "#{id}_Y") == variable(variables:, name: "#{from}_Y") + variable(variables:, name: "#{to}_Y")
          ]
        end
      end
  end
end

