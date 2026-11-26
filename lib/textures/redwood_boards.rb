module Kvetchup
  module Textures
    # Vertical redwood fence boards (1x6, 5-1/2" face) with streaky grain, the
    # odd knot, and board-to-board color variation.
    module RedwoodBoards
      SOURCE = __FILE__
      BOARD = 5.5                  # inches
      SIZE = [33, 72].freeze       # six boards wide, one fence tall
      PPI = 8
      SEAM = 0.08                  # gap between boards, inches
      PALETTE = [
        [0.72, 0.45, 0.32], [0.66, 0.40, 0.28], [0.60, 0.37, 0.26],
        [0.74, 0.50, 0.36], [0.55, 0.35, 0.25], [0.68, 0.44, 0.31],
      ].freeze
      GAP = [0.20, 0.13, 0.09].freeze

      class << self
        def generate(seed: 11)
          rng = Random.new(seed)
          width, height = SIZE.map { |s| s * PPI }
          maps = MapSet.new(width, height)
          streaks = Fractal.new(seed, 66, 3, octaves: 3)
          fine = Fractal.new(seed + 9, 264, 24, octaves: 2)
          boards = (SIZE[0] / BOARD).round.times.map do
            { color: (shade = 0.9 + rng.rand * 0.2; PALETTE.sample(random: rng).map { |c| c * shade }),
              knots: Array.new(rng.rand(3)) { [0.8 + rng.rand * 3.9, rng.rand * SIZE[1], 0.25 + rng.rand * 0.35] } }
          end

          height.times do |py|
            iy = (py + 0.5) / PPI
            v = py.to_f / height
            width.times do |px|
              ix = (px + 0.5) / PPI
              index = (ix / BOARD).floor
              local = ix - index * BOARD
              u = px.to_f / width
              if local < SEAM || local > BOARD - SEAM
                maps.set(px, py, GAP, 0.0, 0.95)
                next
              end
              board = boards[index]
              grain = streaks.at(u, v) * 0.7 + fine.at(u, v) * 0.3
              tone = 0.78 + 0.4 * grain
              knot = knot_shade(board[:knots], local, iy)
              rgb = board[:color].map { |c| c * tone * (1 - 0.55 * knot) }
              edge = [local - SEAM, BOARD - SEAM - local].min
              rise = [edge / 0.12, 1.0].min * (0.96 + 0.04 * grain)
              maps.set(px, py, rgb, rise, 0.74 + 0.14 * (1 - grain))
            end
          end
          maps.finish_normals(depth: 0.06, ppi: PPI)
        end

        private

        # 0..1 darkening from the knots on a board, with a faint ring.
        def knot_shade(knots, x, y)
          knots.inject(0.0) do |shade, (kx, ky, r)|
            dy = [(y - ky).abs, SIZE[1] - (y - ky).abs].min
            d = Math.sqrt(((x - kx) / r)**2 + (dy / (r * 1.6))**2)
            k = if d < 1 then 1.0
                elsif d < 1.6 then 0.35 * (1 - (d - 1) / 0.6)
                else 0.0
                end
            [shade, k].max
          end
        end
      end
    end
  end
end
