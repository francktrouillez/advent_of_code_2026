require_relative "../helpers/Solution"

module Day09
  class Solution < ::Solution
    def generate_output_1
      board = initial_board(input:)
      solved_board = solve(board:)
      compute_board_print_time(board: solved_board)
    end

    def generate_output_2
      board = initial_board(input:)
      solved_board = solve_with_one_loop(board:)
      compute_board_print_time(board: solved_board)
    end

    private

      OBSTRUCTION = "#"
      DAMAGED_TRACE = "."
      VERTICAL_TRACE = "|"
      HORIZONTAL_TRACE = "-"
      RIGHT_UP_TRACE = "L"
      RIGHT_DOWN_TRACE = "F"
      LEFT_UP_TRACE = "J"
      LEFT_DOWN_TRACE = "7"
      private_constant :OBSTRUCTION, :DAMAGED_TRACE, :VERTICAL_TRACE, :HORIZONTAL_TRACE, :RIGHT_UP_TRACE, :RIGHT_DOWN_TRACE, :LEFT_UP_TRACE, :LEFT_DOWN_TRACE

      UP = "UP"
      DOWN = "DOWN"
      LEFT = "LEFT"
      RIGHT = "RIGHT"
      DIRECTIONS = [UP, DOWN, LEFT, RIGHT].freeze
      private_constant :UP, :DOWN, :LEFT, :RIGHT


      def initial_board(input:)
        board = {}
        input.each_with_index do |row, y|
          row.split("").each_with_index do |tile, x|
            board[x] ||= {}
            board[x][y] = tile
          end
        end
        board
      end

      def print_board(board:)
        max_y = board.size
        max_x = board.values.first.size
        max_y.times do |y|
          row = ""
          max_x.times do |x|
            row += board[x][y]
          end
          puts row
        end
      end

      def deep_copy(board:)
        new_board = board.dup
        new_board.each { |key, value| new_board[key] = value.dup }
        new_board
      end

      def solve(board:)
        board = deep_copy(board:)
        loop do
          new_tile_changed = false
          board.each do |x, column|
            column.each do |y, tile|
              next unless tile == DAMAGED_TRACE

              tiles = candidate_tiles(board:, x:, y:)
              return nil if tiles.empty?
              next unless tiles.size == 1

              board[x][y] = tiles.first
              new_tile_changed = true
            end
          end
          break unless new_tile_changed
        end
        return nil if board_contains_inner_loop?(board:)

        board
      end

      def adjacents_tiles(x:, y:, board:)
        {
          UP => board.dig(x, y - 1),
          DOWN => board.dig(x, y + 1),
          RIGHT => board.dig(x + 1, y),
          LEFT => board.dig(x - 1, y)
        }
      end

      BASE_PRINT_TIME_PER_TILE = {
        VERTICAL_TRACE => 2,
        HORIZONTAL_TRACE => 3,
        RIGHT_DOWN_TRACE => 5,
        LEFT_DOWN_TRACE => 7,
        RIGHT_UP_TRACE => 11,
        LEFT_UP_TRACE => 13
      }.freeze

      def compute_board_print_time(board:)
        max_y = board.size
        max_x = board.values.first.size
        sum = 0
        max_x.times do |x|
          max_y.times do |y|
            sum += compute_tile_print_time(board:, x:, y:)
          end
        end
        sum
      end

      def compute_tile_print_time(board:, x:, y:)
        tile = board[x][y]
        return 0 if tile == OBSTRUCTION || tile == DAMAGED_TRACE

        BASE_PRINT_TIME_PER_TILE[tile] * position_factor(x:, y:)
      end

      def position_factor(x:, y:)
        1 + y + 1000 * x
      end

      def solve_with_one_loop(board:)
        board = solve(board:)
        return nil if board.nil?

        damaged_positions = board.flat_map { |x, column| column.filter_map { |y, tile| [x, y] if tile == DAMAGED_TRACE } }
        return board if damaged_positions.empty? # SOLUTION :)

        x, y = damaged_positions.min_by { |dx, dy| candidate_tiles(board:, x: dx, y: dy).size }
        candidate_tiles(board:, x:, y:).each do |tile|
          new_board = deep_copy(board:)
          new_board[x][y] = tile
          solved_board = solve_with_one_loop(board: new_board)

          return solved_board if solved_board
        end

        nil
      end

      EXITS_FROM_TILE = {
        VERTICAL_TRACE => [UP, DOWN].freeze,
        HORIZONTAL_TRACE => [LEFT, RIGHT].freeze,
        RIGHT_UP_TRACE => [UP, RIGHT].freeze,
        LEFT_UP_TRACE => [UP, LEFT].freeze,
        RIGHT_DOWN_TRACE => [DOWN, RIGHT].freeze,
        LEFT_DOWN_TRACE => [DOWN, LEFT].freeze
      }.freeze

      OPPOSITE_DIRECTION = { UP => DOWN, DOWN => UP, LEFT => RIGHT, RIGHT => LEFT }.freeze

      def candidate_tiles(board:, x:, y:)
        adjacents = adjacents_tiles(x:, y:, board:)
        EXITS_FROM_TILE.keys.filter do |tile|
          DIRECTIONS.all? do |direction|
            adjacent = adjacents[direction]
            adjacent_points_here = EXITS_FROM_TILE[adjacent]&.include?(OPPOSITE_DIRECTION[direction]) || false
            if EXITS_FROM_TILE[tile].include?(direction)
              adjacent == DAMAGED_TRACE || adjacent_points_here
            else
              !adjacent_points_here
            end
          end
        end
      end

      def next_damaged_tile_position(board:)
        board.each do |x, column|
          column.each { |y, tile| return { x:, y: } if tile == DAMAGED_TRACE}
        end
        nil
      end

      START_DIRECTION_FROM_TILE = {
        VERTICAL_TRACE => DOWN,
        HORIZONTAL_TRACE => RIGHT,
        RIGHT_UP_TRACE => UP,
        LEFT_UP_TRACE => UP,
        RIGHT_DOWN_TRACE => RIGHT,
        LEFT_DOWN_TRACE => DOWN
      }.freeze

      def board_contains_inner_loop?(board:)
        traces_count = board.sum { |_, column| column.count { |_, tile| tile != OBSTRUCTION } }
        candidates = Set.new(board.flat_map { |x, column| column.filter_map { |y, tile| [x, y] if EXITS_FROM_TILE.key?(tile) } })

        until candidates.empty?
          start = candidates.first
          current_x, current_y = start
          direction = START_DIRECTION_FROM_TILE[board[current_x][current_y]]
          loop_size = 0
          loop do
            candidates.delete([current_x, current_y])
            loop_size += 1
            current_x, current_y = next_position_from_direction(direction:, x: current_x, y: current_y).values_at(:x, :y)
            return loop_size != traces_count if [current_x, current_y] == start

            tile = board.dig(current_x, current_y)
            break if tile == DAMAGED_TRACE
            return true if tile.nil? || tile == OBSTRUCTION
            break unless candidates.include?([current_x, current_y])

            direction = next_direction_from_tile(tile:, direction:)
            return true if direction.nil?
          end
        end
        false
      end

      NEXT_POSITION_FROM_DIRECTION = {
        DOWN => { x: 0, y: 1 }.freeze,
        UP => { x: 0, y: -1 }.freeze,
        RIGHT => { x: 1, y: 0 }.freeze,
        LEFT => { x: -1, y: 0 }.freeze
      }.freeze

      NEXT_DIRECTION_FROM_DIRECTION_AND_TILE = {
        DOWN => {
          VERTICAL_TRACE => DOWN,
          RIGHT_UP_TRACE => RIGHT,
          LEFT_UP_TRACE => LEFT
        }.freeze,
        UP => {
          VERTICAL_TRACE => UP,
          RIGHT_DOWN_TRACE => RIGHT,
          LEFT_DOWN_TRACE => LEFT
        }.freeze,
        RIGHT => {
          HORIZONTAL_TRACE => RIGHT,
          LEFT_UP_TRACE => UP,
          LEFT_DOWN_TRACE => DOWN
        }.freeze,
        LEFT => {
          HORIZONTAL_TRACE => LEFT,
          RIGHT_UP_TRACE => UP,
          RIGHT_DOWN_TRACE => DOWN
        }.freeze
      }.freeze

      def next_position_from_direction(direction:, x:, y:)
        offset = NEXT_POSITION_FROM_DIRECTION[direction]
        { x: x + offset[:x], y: y + offset[:y] }
      end

      def next_direction_from_tile(tile:, direction:)
        NEXT_DIRECTION_FROM_DIRECTION_AND_TILE[direction][tile]
      end
  end
end

