module Kvetchup
  module Textures
    # Plain redwood grain, no board seams, for lumber: posts, rails, caps,
    # kickboards. Grain runs up the image; the renderer turns it to follow
    # each piece's length (Materials grain: true).
    module RedwoodGrain
      SOURCE = __FILE__
      SIZE = [6, 48].freeze
      PPI = 16
      COLOR = [0.68, 0.43, 0.30].freeze
      KNOTS = [[1.8, 9.0, 0.3], [4.4, 33.0, 0.22]].freeze   # x, y, radius in inches

      class << self
        def generate(seed: 23)
          width, height = SIZE.map { |s| s * PPI }
          maps = MapSet.new(width, height)
          streaks = Fractal.new(seed, 12, 2, octaves: 4)
          fine = Fractal.new(seed + 3, 48, 16, octaves: 2)
          tone_band = Fractal.new(seed + 7, 2, 1, octaves: 1)
          height.times do |py|
            iy = (py + 0.5) / PPI
            v = py.to_f / height
            width.times do |px|
              ix = (px + 0.5) / PPI
              u = px.to_f / width
              grain = streaks.at(u, v) * 0.7 + fine.at(u, v) * 0.3
              knot = knot_shade(ix, iy)
              tone = (0.8 + 0.36 * grain) * (0.92 + 0.16 * tone_band.at(u, v)) * (1 - 0.5 * knot)
              maps.set(px, py, COLOR.map { |c| c * tone }, 0.9 + 0.1 * grain, 0.72 + 0.14 * (1 - grain))
            end
          end
          maps.finish_normals(depth: 0.04, ppi: PPI)
        end

        private

        def knot_shade(x, y)
          KNOTS.inject(0.0) do |shade, (kx, ky, r)|
            d = Math.sqrt(((x - kx) / r)**2 + ((y - ky) / (r * 1.8))**2)
            [shade, d < 1 ? 1.0 : (d < 1.7 ? 0.3 * (1.7 - d) / 0.7 : 0.0)].max
          end
        end
      end
    end
  end
end
