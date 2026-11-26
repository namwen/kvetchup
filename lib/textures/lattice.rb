module Kvetchup
  module Textures
    # Diagonal redwood lattice (1-1/2" slats crossing at 45 degrees) with see-
    # through openings, for lattice fence toppers. The color map carries
    # transparency, so the gaps show what's behind.
    module Lattice
      SOURCE = __FILE__
      SIZE = [8, 8].freeze         # two slat repeats each way
      PPI = 24                     # fine, since slat edges are what you see
      REPEAT = 4.0                 # slat-to-slat distance along the rail, inches
      SLAT = 1.5                   # slat width, inches
      COLOR = [0.70, 0.45, 0.32].freeze

      class << self
        def generate(seed: 5)
          width, height = SIZE.map { |s| s * PPI }
          maps = MapSet.new(width, height, alpha: true)
          grain = Fractal.new(seed, 16, 16, octaves: 3)
          across = SLAT * Math.sqrt(2)  # slat width measured along the rail
          height.times do |py|
            iy = (py + 0.5) / PPI
            width.times do |px|
              ix = (px + 0.5) / PPI
              front = (ix + iy) % REPEAT
              back = (ix - iy) % REPEAT
              g = grain.at(px.to_f / width, py.to_f / height)
              if front < across
                edge = [front, across - front].min / across
                maps.set(px, py, COLOR.map { |c| c * (0.85 + 0.3 * g) }, 0.6 + 0.4 * [edge * 4, 1].min, 0.8)
              elsif back < across
                edge = [back, across - back].min / across
                maps.set(px, py, COLOR.map { |c| c * (0.72 + 0.25 * g) }, 0.2 + 0.3 * [edge * 4, 1].min, 0.85)
              else
                maps.set(px, py, [0, 0, 0], 0.0, 1.0, 0.0)
              end
            end
          end
          maps.finish_normals(depth: 0.25, ppi: PPI)
        end
      end
    end
  end
end
