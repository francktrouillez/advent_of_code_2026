require_relative "../helpers/Solution"

module Day08
  class Solution < ::Solution
    def generate_output_1
      seed, password_start, password_length = parse_input(input:).values_at(:seed, :password_start, :password_length)
      generate_password(seed:, password_start:, password_length:)
    end

    def generate_output_2
      seed, password_start, password_length = parse_input(input:).values_at(:seed, :password_start, :password_length)
      password_start += PROTOCOL_VALUE
      generate_password(seed:, password_start:, password_length:)
    end

    private

      PROTOCOL_VALUE = 100000000000000
      private_constant :PROTOCOL_VALUE

      def parse_input(input:)
        input.each_with_object({}) do |line, object|
          value = line.match(/\w+$/).to_s
          object[:seed] = value if line.start_with?("Seed")
          object[:password_start] = value.to_i if line.start_with?("Password start")
          object[:password_length] = value.to_i if line.start_with?("Password length")
        end
      end

      def generate_password(seed:, password_start:, password_length:)
        indexes = password_length.times.map { |i| password_start - 1 + i }
        indexes.map do |index|
          character_for(index:, seed:)
        end.join
      end

      # We saw the following pattern:
      # If we take the seed 'abcde', we can see that we have blocks being replicated (and reversed)
      # Block 0 -> a
      # Block 1 -> c b
      # Block 2 -> e d c
      # Block 3 -> c a e d
      # ...
      #
      # To find the index of the start of Block N, we see that we have something like this:
      # n + (n - 1) + (n - 2) + (n - 3) + ... + (n - n)
      # which also corresponds to the sum of integers between 1 and n, which has an easy formula:
      # (n * (n + 1)) / 2
      #
      # To find the block of an index X, what we can do is pose the following inequation:
      # (n * (n + 1)) / 2 <= X
      # <=> n**2 + n - 2x <= 0
      # since we know that the index X has to be after the start of that block
      #
      # Resolving (n * (n + 1)) / 2 <= X for n gives:
      # n <= ((-1 +- sqrt(1 + 8 * X)) / 2)
      #
      # We discard the negative radical, and here's what we have
      #
      # Of course, since we don't start from index 0, we need to remove the offset introduced by the seed
      def block_from_index(index:, seed_length:)
        ((-1 + Math.sqrt(1 + 8 * (index - seed_length))) / 2).to_i
      end

      def starting_index_for_block(block:, seed_length:)
        block * (block + 1) / 2 + seed_length
      end

      def relative_index_in_block(block:, index:, seed_length:)
        index - starting_index_for_block(block:, seed_length:)
      end

      # The size of the mirrored part for Block N is N
      def mirrored_relative_index_in_block(block:, index:, seed_length:)
        block - relative_index_in_block(block:, index:, seed_length:)
      end

      # We know that the mirrored part for Block N starts at index N
      # So we just need to add its relative index from N
      def mirrored_index(index:, seed_length:)
        block = block_from_index(index:, seed_length:)
        block + mirrored_relative_index_in_block(block:, index:, seed_length:)
      end

      def character_for(index:, seed:)
        current_index = index
        seed_length = seed.length
        until current_index < seed_length
          current_index = mirrored_index(index: current_index, seed_length:)
        end
        seed[current_index]
      end
  end
end

