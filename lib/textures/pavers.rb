module Kvetchup
  module Textures
    # Tumbled concrete pavers in assorted sizes (up to 14" x 12"), laid in
    # random-width courses with sand joints, in a gray, charcoal and warm
    # brown blend.
    module Pavers
      SOURCE = __FILE__
      SIZE = [60, 60].freeze       # inches one tile covers
      PPI = 8                      # pixels per inch
      COURSE = [6, 12].freeze      # course heights, inches
      LENGTH = [6, 14].freeze      # paver lengths, inches
      JOINT = 0.2                  # inches
      BEVEL = 0.45                 # tumbled edge, inches
      PALETTE = [
        [[0.52, 0.51, 0.50], 4],   # gray
        [[0.42, 0.40, 0.40], 3],   # dark gray
        [[0.50, 0.43, 0.40], 3],   # warm brown-gray
        [[0.59, 0.57, 0.55], 2],   # light gray
        [[0.35, 0.34, 0.35], 1],   # charcoal
      ].freeze
      SAND = [0.36, 0.34, 0.31].freeze

      class << self
        def generate(seed: 7)
          rng = Random.new(seed)
          width, height = SIZE.map { |s| s * PPI }
          maps = MapSet.new(width, height)
          mottle = Fractal.new(seed, 6, 6)
          grain = Fractal.new(seed + 50, 48, 48, octaves: 2)

          y = 0
          partition(SIZE[1], COURSE, rng).each do |course|
            x = rng.rand(SIZE[0])
            partition(SIZE[0], LENGTH, rng).each do |length|
              # Some tall courses hold two short pavers stacked, as in the photo.
              if course >= 12 && length <= 9 && rng.rand < 0.5
                half = course / 2
                paint(maps, [x, y, length, half], pick_color(rng), rng.rand, mottle, grain)
                paint(maps, [x, y + half, length, course - half], pick_color(rng), rng.rand, mottle, grain)
              else
                paint(maps, [x, y, length, course], pick_color(rng), rng.rand, mottle, grain)
              end
              x += length
            end
            y += course
          end
          maps.finish_normals(depth: 0.3, ppi: PPI)
        end

        private

        # Random lengths within range that add up to total exactly.
        def partition(total, range, rng)
          min, max = range
          parts = []
          left = total
          while left > 0
            if left <= max
              parts << left
              break
            end
            part = rng.rand(min..[max, left - min].min)
            parts << part
            left -= part
          end
          parts
        end

        def pick_color(rng)
          r = rng.rand(PALETTE.map(&:last).inject(:+))
          PALETTE.each do |color, weight|
            if r < weight
              shade = 0.92 + rng.rand * 0.16
              return color.map { |c| c * shade }
            end
            r -= weight
          end
        end

        # Paint one paver (x, y, w, h in inches; x may run past the tile and
        # wraps) plus the half joint around it.
        def paint(maps, rect, color, shift, mottle, grain)
          x0, y0, w, h = rect
          (y0 * PPI...(y0 + h) * PPI).each do |py|
            (x0 * PPI...(x0 + w) * PPI).each do |px|
              ix = (px + 0.5) / PPI
              iy = (py + 0.5) / PPI
              edge = [ix - x0, x0 + w - ix, iy - y0, y0 + h - iy].min - JOINT / 2
              wx = px % maps.color.width
              u = wx.to_f / maps.color.width
              v = py.to_f / maps.color.height
              fine = grain.at(u, v)
              if edge <= 0
                tone = 0.9 + 0.2 * fine
                maps.set(wx, py, SAND.map { |c| c * tone }, 0.0, 0.95)
              else
                t = [edge / BEVEL, 1.0].min
                rise = t * t * (3 - 2 * t)
                patch = mottle.at(u + shift, v + shift)
                tone = (0.86 + 0.26 * patch) * (0.78 + 0.22 * rise) * (0.94 + 0.12 * fine)
                maps.set(wx, py, color.map { |c| c * tone }, rise * (0.92 + 0.08 * fine), 0.78 + 0.12 * fine)
              end
            end
          end
        end
      end
    end
  end
end
