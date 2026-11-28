module Kvetchup
  module Textures
    # Smooth-sanded, untreated redwood decking: fine, straight, low-contrast
    # grain in a warm red-brown, no knots or board seams, and a smoother
    # surface than the rough fence boards. Grain runs up the image; the
    # renderer turns it along each board (Materials grain: true).
    module RedwoodSanded
      SOURCE = __FILE__
      SIZE = [6, 48].freeze
      PPI = 16
      COLOR = [0.62, 0.32, 0.21].freeze

      class << self
        def generate(seed: 31)
          width, height = SIZE.map { |s| s * PPI }
          maps = MapSet.new(width, height)
          rings = Fractal.new(seed, 24, 2, octaves: 3)       # fine growth lines
          drift = Fractal.new(seed + 5, 3, 1, octaves: 2)    # slow color drift
          pores = Fractal.new(seed + 9, 96, 48, octaves: 1)  # sanded surface
          height.times do |py|
            v = py.to_f / height
            width.times do |px|
              u = px.to_f / width
              # Growth lines: thin darker bands where the ring noise crosses a
              # threshold, nudged sideways by the slow drift so they waver.
              ring = rings.at(u + 0.04 * drift.at(u, v), v)
              line = ((ring * 9) % 1.0) < 0.12 ? 1.0 : 0.0
              tone = (0.9 + 0.16 * drift.at(u, v)) * (1 - 0.1 * line) * (0.98 + 0.04 * pores.at(u, v))
              maps.set(px, py, COLOR.map { |c| c * tone }, 1.0 - 0.15 * line, 0.55 + 0.08 * line)
            end
          end
          maps.finish_normals(depth: 0.01, ppi: PPI)
        end
      end
    end
  end
end
