module Kvetchup
  module Rules
    # Maximum deck joist spans. Every rule file records where its numbers come
    # from and whether someone has checked them against the source document.
    module JoistSpans
      SOURCE = "IRC Table R507.6 (deck joist spans)".freeze

      # The values below were entered from memory, not copied from the code book.
      # Check them against the edition your jurisdiction uses, then set this true.
      VERIFIED = false

      ASSUMPTIONS = [
        "No. 2 grade or better, wet service",
        "40 psf live load + 10 psf dead load, no snow load",
        "L/360 deflection",
        "Span measured from the face of the ledger to the beam centerline",
        "Your local code may differ; it wins",
      ].freeze

      def self.ft_in(feet, inches = 0)
        feet * 12.0 + inches
      end

      # species group => joist spacing (in, on center) => size => max span (in)
      TABLE = {
        southern_pine: {
          12 => { "2x6" => ft_in(9, 11), "2x8" => ft_in(13, 1), "2x10" => ft_in(16, 2), "2x12" => ft_in(18) },
          16 => { "2x6" => ft_in(9), "2x8" => ft_in(11, 10), "2x10" => ft_in(14), "2x12" => ft_in(16, 6) },
          24 => { "2x6" => ft_in(7, 7), "2x8" => ft_in(9, 8), "2x10" => ft_in(11, 5), "2x12" => ft_in(13, 6) },
        },
        douglas_fir_larch_hem_fir_spf: {
          12 => { "2x6" => ft_in(9, 6), "2x8" => ft_in(12, 6), "2x10" => ft_in(15, 8), "2x12" => ft_in(18) },
          16 => { "2x6" => ft_in(8, 8), "2x8" => ft_in(11, 1), "2x10" => ft_in(13, 7), "2x12" => ft_in(15, 9) },
          24 => { "2x6" => ft_in(7, 2), "2x8" => ft_in(9, 1), "2x10" => ft_in(11, 1), "2x12" => ft_in(12, 10) },
        },
        redwood_cedar_ponderosa_red_pine: {
          12 => { "2x6" => ft_in(8, 10), "2x8" => ft_in(11, 8), "2x10" => ft_in(14, 11), "2x12" => ft_in(17, 5) },
          16 => { "2x6" => ft_in(8), "2x8" => ft_in(10, 7), "2x10" => ft_in(13), "2x12" => ft_in(15, 1) },
          24 => { "2x6" => ft_in(6, 10), "2x8" => ft_in(8, 8), "2x10" => ft_in(10, 7), "2x12" => ft_in(12, 4) },
        },
      }.freeze

      Entry = Struct.new(:max_span, :spacing)

      # Spacings between table columns use the next wider column, which is
      # conservative. Returns nil when the table has nothing for these inputs.
      def self.lookup(species_group:, size:, spacing:)
        columns = TABLE[species_group] or return nil
        column = columns.keys.sort.find { |s| s >= spacing.to_f - 1e-6 } or return nil
        span = columns[column][size.to_s] or return nil
        Entry.new(span, column)
      end

      def self.citation
        VERIFIED ? SOURCE : "#{SOURCE}, values not yet verified"
      end
    end
  end
end
