require_relative "../helpers/Solution"

module Day06
  class Solution < ::Solution
    def generate_output_1
      graph = graph_from_edges(edges: edges(instructions: input))
      distances_from_corners = corners(graph:).map { |corner| dijkstra(graph:, start: corner) }
      distances_from_corners.flat_map(&:to_a).group_by(&:itself).transform_values(&:size).sort_by(&:last).last.first.first
    end

    def generate_output_2
      graph = graph_from_edges(edges: edges(instructions: input))
      light_vertex_to_find = light_vertex_to_find(instructions: input)
      distances_from_vertex_to_find = dijkstra(graph:, start: light_vertex_to_find)
      light_positions = light_positions(instructions: input)
      distances_from_light_positions = light_positions.to_h { |vertex, _position| [vertex, dijkstra(graph:, start: vertex)] }

      # Ideally, the interesection of the 3 lights gives a single position, but unfortunately, that's not the case :(
      # Also, I was lazy enough to not try to build an entire map of everything with rotations etc.
      # So, I just tried to find more known positions, using the 3 points I already know. We're unfortunate that the point to find
      # isn't uniquely defined with the previous 3 points (probably it is if you do rotations, etc.), but there were some points where positions
      # are uniquely defined. Thanks to those new points in addition to the 3 lights I know already, I can iterate until
      # all those points allow me to pinpoint the exact and unique position of the light we're trying to find :)

      possible_positions_for_known_positions = light_positions.map { |vertex, position| possible_positions(from: position, distance: distances_from_vertex_to_find[vertex])}
      known_positions = light_positions.dup

      until (solutions = possible_positions_for_known_positions.reduce(&:intersection)).size <= 1
        loop do
          candidate_vertex = graph.keys.sample
          candidate_positions = known_positions.map { |vertex, position| possible_positions(from: position, distance: distances_from_light_positions[vertex][candidate_vertex])}.reduce(&:intersection)
          next unless candidate_positions.size == 1

          candidate_position = candidate_positions.first

          known_positions.merge!({ candidate_vertex => candidate_position })
          distances_from_light_positions[candidate_vertex] = dijkstra(graph:, start: candidate_vertex)
          possible_positions_for_known_positions += [possible_positions(from: candidate_position, distance: distances_from_vertex_to_find[candidate_vertex])]
          break
        end
      end
      solutions.first.values.join(",")
    end

    private

      def edges(instructions:)
        instructions.filter { |instruction| instruction.start_with?(/[0-9]/) }
                    .flat_map { |instruction| edges_from_instruction(instruction:) }
      end

      def edges_from_instruction(instruction:)
        source, *destinations = instruction.scan(/[0-9]+/).map(&:to_i)
        destinations.map { |destination| [source, destination] }
      end

      def graph_from_edges(edges:)
        edges.each_with_object({}) do |edge, object|
          object[edge.first] ||= Set.new([])
          object[edge.last] ||= Set.new([])
          object[edge.first].add(edge.last)
          object[edge.last].add(edge.first)
        end
      end

      def corners(graph:)
        graph.filter { |source, destinations| destinations.size == 2 }.map(&:first)
      end

      def dijkstra(graph:, start:)
        distances = {}
        candidates = [{ vertex: start, distance: 0 }]
        until candidates.empty?
          candidate = candidates.shift
          next if distances.key?(candidate[:vertex])

          candidates += graph[candidate[:vertex]].reject { |vertex| distances.key?(vertex) }
                                                 .map { |vertex| { vertex:, distance: candidate[:distance] + 1}}
          distances[candidate[:vertex]] = candidate[:distance]
        end
        distances
      end

      def light_positions(instructions:)
        instructions.filter { |instruction| instruction.start_with?("Light") }
                    .to_h do |instruction|
          vertex, x, y = instruction.scan(/[0-9]+/).map(&:to_i)
          [vertex, { x:, y: }]
        end
      end

      def light_vertex_to_find(instructions:)
        instructions.find { |instruction| instruction.start_with?("Unknown") }.scan(/[0-9]+/).first.to_i
      end

      def possible_positions(from:, distance:)
        ((from[:x] - distance)..(from[:x] + distance)).flat_map do |x|
          remaining_distance = distance - (from[:x] - x).abs
          [{ x:, y: from[:y] - remaining_distance }, { x:, y: from[:y] + remaining_distance }]
        end.uniq
      end
  end
end

