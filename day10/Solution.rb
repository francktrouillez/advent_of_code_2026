require_relative "../helpers/Solution"

module Day10
  class Solution < ::Solution
    def generate_output_1
      maps = maps_from_input(input:)
      maps.map { |map| solve(map:) }.reduce(&:*)
    end

    def generate_output_2
      maps = maps_from_input(input:)
      maps.map { |map| solve_broadcast(map:) }.reduce(&:*)
    end

    private

      PATH = "."
      CRYSTAL = "#"
      ROBOT = "@"
      SHELTER = "S"

      UP = "U"
      DOWN = "D"
      LEFT = "L"
      RIGHT = "R"
      INSTRUCTIONS = [UP, DOWN, LEFT, RIGHT].freeze
      DELTAS = { UP => { x: 0, y: -1 }, DOWN => { x: 0, y: 1 }, LEFT => { x: -1, y: 0 }, RIGHT => { x: 1, y: 0 } }.freeze

      def maps_from_input(input:)
        maps = []
        current_map_lines = []
        input.each do |line|
          if line != ""
            current_map_lines.append(line)
          else
            maps.append(current_map_lines)
            current_map_lines = []
          end
        end
        maps.append(current_map_lines)
        maps.map { |lines| parse_map(lines:) }
      end

      def parse_map(lines:)
        map = {}
        lines.each.with_index do |line, y|
          line.split("").each.with_index do |tile, x|
            map[x] ||= {}
            map[x][y] = tile
          end
        end
        map
      end

      def deep_copy(map:)
        new_map = map.dup
        new_map.each { |key, value| new_map[key] = value.dup }
        new_map
      end

      def solve_broadcast(map:)
        shelters = shelter_positions(map:)
        dijkstra_by_shelter = shelters.map { |shelter| dijkstra(map:, x: shelter[:x], y: shelter[:y]) }
        steps_by_robots = { robots_positions(map:) => 0 }
        queue = [{ map:, steps: 0, score: heuristic(map:, dijkstra_by_shelter:) }]

        until queue.empty?
          entry = queue.shift
          remaining = entry[:score] - entry[:steps]
          return entry[:steps] if remaining.zero?

          INSTRUCTIONS.each do |direction|
            new_map = deep_copy(map: entry[:map])
            move!(direction:, map: new_map, shelters:)
            robots = robots_positions(map: new_map)
            known_steps = steps_by_robots[robots]
            next if !known_steps.nil? && known_steps <= entry[:steps] + 1

            estimate = heuristic(map: new_map, dijkstra_by_shelter:)
            next if estimate == Float::INFINITY

            steps_by_robots[robots] = entry[:steps] + 1
            new_entry = { map: new_map, steps: entry[:steps] + 1, score: entry[:steps] + 1 + estimate }
            index = queue.index { |queued| queued[:score] > new_entry[:score] } || queue.size
            queue.insert(index, new_entry)
          end
        end

        raise "No solution"
      end

      def move!(direction:, map:, shelters:)
        if direction == UP
          move_up!(map:, shelters:)
        elsif direction == DOWN
          move_down!(map:, shelters:)
        elsif direction == RIGHT
          move_right!(map:, shelters:)
        elsif direction == LEFT
          move_left!(map:, shelters:)
        end
      end

      def move_up!(map:, shelters:)
        robots = robots_positions(map:)
        robots.sort_by { |position| position[:y] }
              .each do |position|
          up_tile = map[position[:x]][position[:y] - 1]
          if up_tile == PATH || up_tile == SHELTER
            map[position[:x]][position[:y] - 1] = ROBOT
            map[position[:x]][position[:y]] = shelters.include?(position) ? SHELTER : PATH
          end
        end
      end

      def move_down!(map:, shelters:)
        robots = robots_positions(map:)
        robots.sort_by { |position| -position[:y] }
              .each do |position|
          down_tile = map[position[:x]][position[:y] + 1]
          if down_tile == PATH || down_tile == SHELTER
            map[position[:x]][position[:y] + 1] = ROBOT
            map[position[:x]][position[:y]] = PATH
          end
        end
      end

      def move_left!(map:, shelters:)
        robots = robots_positions(map:)
        robots.sort_by { |position| position[:x] }
              .each do |position|
          left_tile = map[position[:x] - 1][position[:y]]
          if left_tile == PATH || left_tile == SHELTER
            map[position[:x] - 1][position[:y]] = ROBOT
            map[position[:x]][position[:y]] = PATH
          end
        end
      end

      def move_right!(map:, shelters:)
        robots = robots_positions(map:)
        robots.sort_by { |position| -position[:x] }
              .each do |position|
          right_tile = map[position[:x] + 1][position[:y]]
          if right_tile == PATH || right_tile == SHELTER
            map[position[:x] + 1][position[:y]] = ROBOT
            map[position[:x]][position[:y]] = PATH
          end
        end
      end

      def heuristic(map:, dijkstra_by_shelter:)
        robots_positions(map:).map do |robot|
          dijkstra_by_shelter.filter_map { |distances| distances[robot] }.min || Float::INFINITY
        end.max
      end

      def solve(map:, shelters: nil)
        shelters ||= shelter_positions(map:)
        robots = robots_positions(map:)
        dijkstras = robots.to_h { |position| [position, dijkstra(map:, x: position[:x], y: position[:y] )]}
        regions = divide_robots_and_shelters(map:, robots:, shelters:, dijkstras:)
        regions.map do |region|
          solve_sub_region(map:, robots: region[:robots], shelters: region[:shelters], dijkstras:)
        end.reduce(&:+)
      end

      def divide_robots_and_shelters(map:, robots:, shelters:, dijkstras:)
        regions = []
        reachable_shelters_per_robot = robots.to_h { |robot| [robot, shelters.intersection(dijkstras[robot].keys)]}
        robots.each do |robot|
          shelters.each do |shelter|
            if reachable_shelters_per_robot[robot].include?(shelter)
              region = regions.find { |region| region[:shelters] == reachable_shelters_per_robot[robot] }
              if region.nil?
                regions.append({ robots: [robot], shelters: reachable_shelters_per_robot[robot] })
              else
                region[:robots].append(robot)
              end
            end
          end
        end
        regions
      end

      def solve_sub_region(map:, robots:, shelters:, dijkstras:)
        best_score = Float::INFINITY
        shelters.permutation(robots.size).each do |candidate_shelters|
          proposed_solution = {}
          candidate_shelters.each_with_index { |shelter, index| proposed_solution[robots[index]] = shelter }
          score = 0
          impossible_solution = false
          proposed_solution.each do |robot, shelter|
            distance = dijkstras.dig(robot, shelter)
            if distance.nil?
              impossible_solution = true
              break
            end
            score += dijkstras[robot][shelter]
          end
          next if impossible_solution

          best_score = score if score < best_score
        end
        best_score
      end

      def robots_positions(map:)
        positions_for_tile(map:, tile: ROBOT)
      end

      def shelter_positions(map:)
        positions_for_tile(map:, tile: SHELTER)
      end

      def positions_for_tile(map:, tile:)
        positions = []
        map.each do |x, column|
          column.each do |y, value|
            positions.append({ x:, y: }) if value == tile
          end
        end
        positions
      end

      def dijkstra(map:, x:, y:)
        distances = {}
        candidates = [{ position: { x:, y: },  distance: 0 }]
        until candidates.empty?
          candidate = candidates.shift
          next if distances.key?(candidate[:position])

          candidates += candidates(map:, x: candidate[:position][:x], y: candidate[:position][:y])
                          .reject { |position| distances.key?(position) }
                          .map { |position| { position:, distance: candidate[:distance] + 1}}
          distances[candidate[:position]] = candidate[:distance]
        end
        distances
      end

      WALKABLE_TILES = [PATH, ROBOT, SHELTER].freeze

      def candidates(map:, x:, y:)
        result = []
        result.append({ x:, y: y + 1 }) if WALKABLE_TILES.include?(map.dig(x, y + 1))
        result.append({ x:, y: y - 1 }) if WALKABLE_TILES.include?(map.dig(x, y - 1))
        result.append({ x: x + 1, y: }) if WALKABLE_TILES.include?(map.dig(x + 1, y))
        result.append({ x: x - 1, y: }) if WALKABLE_TILES.include?(map.dig(x - 1, y))
        result
      end
  end
end

