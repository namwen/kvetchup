module Kvetchup
  module Parts
    # A plain box, e.g. a wall block or a window panel; min corner at the origin.
    def self.block(name:, size:, material:, tag:, existing: false, role: nil)
      Part.new(name: name, size: size, material: material, tag: tag, existing: existing, role: role)
    end

    # A single upright face along local x, width by height, with no thickness.
    def self.sheet(name:, width:, height:, material:, tag:, existing: false, role: nil)
      Part.new(name: name, shape: :sheet, size: [width, 0, height], material: material, tag: tag,
               existing: existing, role: role)
    end

    # A flat outline extruded upward: slabs, patios, building footprints.
    # points: [[x, y], ...] in local coordinates, in order around the outline.
    def self.prism(name:, points:, height:, material:, tag:, existing: false, role: nil)
      xs = points.map { |p| p[0].to_f }
      ys = points.map { |p| p[1].to_f }
      size = [xs.max - xs.min, ys.max - ys.min, height]
      Part.new(name: name, shape: :prism, profile: points, size: size, material: material, tag: tag,
               existing: existing, role: role)
    end
  end
end
