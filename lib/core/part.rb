module Kvetchup
  # One physical piece: a board, a footing, a wall. Its geometry starts at its
  # own local origin; the assembly that adds it decides where it goes.
  #   :box      size [x, y, z], min corner at the origin
  #   :cylinder size [diameter, diameter, height], base center at the origin
  #   :prism    a 2D profile ([[x, y], ...] in the xy plane) extruded up by
  #             height; size is its bounding box
  #   :model    an object from a third-party SketchUp file in assets/models,
  #             scaled to fill size [x, y, z]; origin at its base center
  #             like :cylinder. source: { file:, object: }. Its own materials
  #             are kept.
  #   :sheet    a single upright face in the xz plane, size [x, 0, z]; for
  #             thin see-through things like lattice, where a box's front and
  #             back faces would stack two textures
  #
  # existing: true marks things already on site (house, old fence). They are
  # drawn for context but left out of cut lists and purchases.
  class Part
    attr_reader :name, :shape, :size, :material, :tag, :stock, :cut_length, :role, :profile, :source

    def initialize(name:, size:, material:, tag:, shape: :box, stock: nil, cut_length: nil, role: nil,
                   profile: nil, existing: false, source: nil)
      @name = name
      @shape = shape
      @size = size.map(&:to_f)
      @material = material
      @tag = tag
      @stock = stock
      @cut_length = cut_length&.to_f
      @role = role
      @profile = profile&.map { |x, y| [x.to_f, y.to_f] }
      @existing = existing
      @source = source
      dims = shape == :sheet ? [@size[0], @size[2]] : @size
      raise ArgumentError, "#{name}: every dimension must be positive (got #{@size.inspect})" unless dims.all?(&:positive?)
      raise ArgumentError, "#{name}: a sheet has no thickness (size [x, 0, z])" if shape == :sheet && !@size[1].zero?
      raise ArgumentError, "#{name}: a model needs source: { file:, object: }" if shape == :model && !(source && source[:file] && source[:object])
      raise ArgumentError, "#{name}: a prism needs a profile of 3+ points" if shape == :prism && (@profile.nil? || @profile.size < 3)

      Materials[material] # fail early on a typo
    end

    def lumber?
      !stock.nil?
    end

    def existing?
      @existing
    end

    def label
      lumber? ? "#{name} #{stock.name} × #{Units.ft_in(cut_length)}" : name
    end

    def corners
      x, y, z = size
      case shape
      when :cylinder, :model then [-x / 2, x / 2].product([-y / 2, y / 2], [0.0, z]).map { |c| Vec3.new(*c) }
      when :prism then profile.product([0.0, z]).map { |(px, py), pz| Vec3.new(px, py, pz) }
      else [0.0, x].product([0.0, y], [0.0, z]).map { |c| Vec3.new(*c) }
      end
    end

    # Cubic inches.
    def volume
      x, y, z = size
      case shape
      when :cylinder then Math::PI * (x / 2)**2 * z
      when :prism then profile_area * z
      when :model then 0.0
      else x * y * z
      end
    end

    # Parts with equal keys share one SketchUp component definition.
    def definition_key
      [:part, name, shape, size.map { |v| v.round(4) }, profile&.flatten&.map { |v| v.round(4) },
       material, tag, stock&.name, existing?, source&.values_at(:file, :object, :fit)]
    end

    private

    def profile_area
      profile.each_with_index.sum do |(x1, y1), i|
        x2, y2 = profile[(i + 1) % profile.size]
        x1 * y2 - x2 * y1
      end.abs / 2
    end
  end
end
