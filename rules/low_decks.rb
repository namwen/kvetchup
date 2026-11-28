module Kvetchup
  module Rules
    # Limits that matter for a deck one step above grade. Like every rule
    # file: where the numbers come from, and whether anyone has checked them.

    # A deck no higher than one stair riser needs no stairs: its edge is the
    # step.
    module Steps
      SOURCE = "IRC/CRC R311.7.5.1 (maximum riser height)".freeze
      VERIFIED = false # entered from memory
      MAX_RISER = 7.75 # inches

      def self.citation
        VERIFIED ? SOURCE : "#{SOURCE}, value not yet verified"
      end
    end

    # Treated wood this close to the ground counts as ground contact and must
    # be rated for it (labelled UC4A or "Ground Contact").
    module GroundContact
      SOURCE = "AWPA U1 use categories; IRC/CRC R317.1".freeze
      VERIFIED = false # entered from memory
      WITHIN = 6.0 # inches above grade

      def self.citation
        VERIFIED ? SOURCE : "#{SOURCE}, value not yet verified"
      end
    end

    # How far apart joists may be under wood decking, by board thickness and
    # whether the boards run square to the joists or on the diagonal. Diagonal
    # boards may turn at most 45 degrees from square.
    module DeckingSpan
      SOURCE = "IRC/CRC Table R507.7 (maximum joist spacing for decking)".freeze
      VERIFIED = false # entered from memory
      MAX_ANGLE = 45.0 # degrees from square to the joists
      # [nominal thickness up to, square, diagonal], inches.
      TABLE = [
        [1.25, 16.0, 12.0], # 5/4 boards (1" actual)
        [2.0, 24.0, 16.0],  # 2x boards
      ].freeze

      def self.max_spacing(actual_thickness, diagonal:)
        row = actual_thickness < 1.5 ? TABLE[0] : TABLE[1]
        diagonal ? row[2] : row[1]
      end

      def self.citation
        VERIFIED ? SOURCE : "#{SOURCE}, value not yet verified"
      end
    end
  end
end
