module Kvetchup
  # A point or vector in inches. Vec3.from accepts arrays and SketchUp points.
  Vec3 = Struct.new(:x, :y, :z) do
    def self.from(v)
      case v
      when Vec3 then v
      when Array then new(*v.map(&:to_f))
      else new(v.x.to_f, v.y.to_f, v.z.to_f)
      end
    end

    def +(other)
      o = Vec3.from(other)
      Vec3.new(x + o.x, y + o.y, z + o.z)
    end

    def -(other)
      o = Vec3.from(other)
      Vec3.new(x - o.x, y - o.y, z - o.z)
    end

    def -@
      Vec3.new(-x, -y, -z)
    end

    def *(scale)
      Vec3.new(x * scale, y * scale, z * scale)
    end

    # deck.anchor(:top_back_center).offset(y: -4.inch)
    def offset(x: 0, y: 0, z: 0)
      Vec3.new(self.x + x, self.y + y, self.z + z)
    end

    def round(digits = 6)
      Vec3.new(x.round(digits), y.round(digits), z.round(digits))
    end

    def inspect
      "(#{x.round(3)}, #{y.round(3)}, #{z.round(3)})"
    end
  end

  Vec3::ZERO = Vec3.new(0.0, 0.0, 0.0).freeze

  # Rigid transform: a 3x3 rotation (rows) plus a translation. `a * b` applies b
  # first, then a, matching how a child's placement nests inside its parent's.
  class Transform
    attr_reader :rows, :origin

    def self.identity
      new([[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]], Vec3::ZERO)
    end

    def self.translation(v)
      new(identity.rows, Vec3.from(v))
    end

    # Counterclockwise about +z when viewed from above.
    def self.rotation_z(degrees)
      rad = degrees.to_f * Math::PI / 180
      c = Math.cos(rad).round(12)
      s = Math.sin(rad).round(12)
      new([[c, -s, 0.0], [s, c, 0.0], [0.0, 0.0, 1.0]], Vec3::ZERO)
    end

    def initialize(rows, origin)
      @rows = rows
      @origin = origin
    end

    def *(other)
      m = (0..2).map { |i| (0..2).map { |j| (0..2).sum { |k| rows[i][k] * other.rows[k][j] } } }
      Transform.new(m, apply(other.origin))
    end

    def apply(point)
      rotate(point) + origin
    end

    def rotate(vector)
      v = Vec3.from(vector)
      Vec3.new(*rows.map { |r| r[0] * v.x + r[1] * v.y + r[2] * v.z })
    end

    # Column-major 16-element array, as Geom::Transformation.new expects.
    def to_a
      r = rows
      [r[0][0], r[1][0], r[2][0], 0.0,
       r[0][1], r[1][1], r[2][1], 0.0,
       r[0][2], r[1][2], r[2][2], 0.0,
       origin.x, origin.y, origin.z, 1.0].map(&:to_f)
    end
  end

  Transform::IDENTITY = Transform.identity
end
