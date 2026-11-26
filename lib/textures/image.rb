require "zlib"

module Kvetchup
  module Textures
    # A tiny RGB image plus the PNG writer the texture generators need. Plain
    # Ruby, so it runs in the terminal and inside SketchUp alike.
    class Image
      attr_reader :width, :height

      # alpha: true adds a transparency channel (cut-outs such as lattice).
      def initialize(width, height, alpha: false)
        @width = width
        @height = height
        @channels = alpha ? 4 : 3
        @data = Array.new(width * height * @channels, 0)
      end

      # Channels are 0.0..1.0 and get clamped; a is ignored without alpha.
      def set(x, y, r, g, b, a = 1.0)
        i = (y * width + x) * @channels
        @data[i] = channel(r)
        @data[i + 1] = channel(g)
        @data[i + 2] = channel(b)
        @data[i + 3] = channel(a) if @channels == 4
      end

      def write_png(path)
        rows = String.new(encoding: Encoding::BINARY)
        stride = width * @channels
        height.times { |y| rows << "\0" << @data[y * stride, stride].pack("C*") }
        png = "\x89PNG\r\n\x1a\n".b
        color_type = @channels == 4 ? 6 : 2
        png << chunk("IHDR", [width, height, 8, color_type, 0, 0, 0].pack("NNCCCCC"))
        png << chunk("IDAT", Zlib::Deflate.deflate(rows, 9))
        png << chunk("IEND", "")
        File.binwrite(path, png)
      end

      private

      def channel(v)
        v = (v * 255).round
        v < 0 ? 0 : (v > 255 ? 255 : v)
      end

      def chunk(type, body)
        body = body.b
        [body.bytesize].pack("N") + type.b + body + [Zlib.crc32(type.b + body)].pack("N")
      end
    end

    # Smooth value noise that repeats every period_x by period_y lattice cells,
    # so textures built from it tile without seams.
    class TileNoise
      def initialize(seed, period_x, period_y)
        rng = Random.new(seed)
        @px = period_x
        @py = period_y
        @grid = Array.new(period_x * period_y) { rng.rand }
      end

      # u, v: position as a fraction of the tile (wraps outside 0..1).
      def at(u, v)
        x = u * @px
        y = v * @py
        x0 = x.floor
        y0 = y.floor
        sx = smooth(x - x0)
        sy = smooth(y - y0)
        a = cell(x0, y0)
        b = cell(x0 + 1, y0)
        c = cell(x0, y0 + 1)
        d = cell(x0 + 1, y0 + 1)
        top = a + (b - a) * sx
        top + (c + (d - c) * sx - top) * sy
      end

      private

      def smooth(t)
        t * t * (3 - 2 * t)
      end

      def cell(i, j)
        @grid[(j % @py) * @px + (i % @px)]
      end
    end

    # Several octaves of TileNoise; returns roughly 0..1.
    class Fractal
      def initialize(seed, period_x, period_y, octaves: 4)
        @layers = (0...octaves).map do |k|
          [TileNoise.new(seed + k * 101, period_x * 2**k, period_y * 2**k), 0.5**k]
        end
        @total = @layers.map(&:last).inject(:+)
      end

      def at(u, v)
        @layers.inject(0.0) { |sum, (noise, amp)| sum + noise.at(u, v) * amp } / @total
      end
    end

    # The three maps a physically based material uses, built together from a
    # height field so they line up.
    class MapSet
      attr_reader :color, :normal, :roughness

      def initialize(width, height, alpha: false)
        @color = Image.new(width, height, alpha: alpha)
        @normal = Image.new(width, height)
        @roughness = Image.new(width, height)
        @height = Array.new(width * height, 0.0)
        @w = width
        @h = height
      end

      def set(x, y, rgb, height, roughness, alpha = 1.0)
        @color.set(x, y, *rgb, alpha)
        @roughness.set(x, y, roughness, roughness, roughness)
        @height[y * @w + x] = height
      end

      # depth: how far height 1.0 stands above 0.0, in inches; ppi: pixels per
      # inch. Encodes OpenGL-style normals (green points up the image).
      def finish_normals(depth:, ppi:)
        k = depth * ppi / 2.0
        @h.times do |y|
          @w.times do |x|
            nx = -(h_at(x + 1, y) - h_at(x - 1, y)) * k
            ny = (h_at(x, y + 1) - h_at(x, y - 1)) * k
            len = Math.sqrt(nx * nx + ny * ny + 1.0)
            @normal.set(x, y, (nx / len + 1) / 2, (ny / len + 1) / 2, (1 / len + 1) / 2)
          end
        end
        self
      end

      def write(paths)
        @color.write_png(paths[:color])
        @normal.write_png(paths[:normal])
        @roughness.write_png(paths[:roughness])
      end

      private

      def h_at(x, y)
        @height[(y % @h) * @w + (x % @w)]
      end
    end
  end
end
