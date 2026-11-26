module Kvetchup
  # One physical piece: a board, a footing. Its geometry starts at its own local
  # origin; the assembly that adds it decides where it goes.
  #   :box      size [x, y, z], min corner at the origin
  #   :cylinder size [diameter, diameter, height], base center at the origin
  class Part
    attr_reader :name, :shape, :size, :material, :tag, :stock, :cut_length, :role

    def initialize(name:, size:, material:, tag:, shape: :box, stock: nil, cut_length: nil, role: nil)
      @name = name
      @shape = shape
      @size = size.map(&:to_f)
      @material = material
      @tag = tag
      @stock = stock
      @cut_length = cut_length&.to_f
      @role = role
      raise ArgumentError, "#{name}: every dimension must be positive (got #{@size.inspect})" unless @size.all?(&:positive?)

      Materials[material] # fail early on a typo
    end

    def lumber?
      !stock.nil?
    end

    def label
      lumber? ? "#{name} #{stock.name} × #{Units.ft_in(cut_length)}" : name
    end

    def corners
      x, y, z = size
      xs, ys = shape == :cylinder ? [[-x / 2, x / 2], [-y / 2, y / 2]] : [[0.0, x], [0.0, y]]
      xs.product(ys, [0.0, z]).map { |c| Vec3.new(*c) }
    end

    # Cubic inches.
    def volume
      x, y, z = size
      shape == :cylinder ? Math::PI * (x / 2)**2 * z : x * y * z
    end

    # Parts with equal keys share one SketchUp component definition.
    def definition_key
      [:part, name, shape, size.map { |v| v.round(4) }, material, tag, stock&.name]
    end
  end
end
