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

    # An object from a third-party model file (see assets/README.md), base
    # centered on the origin. object: nil uses the whole file. fit: :stretch
    # scales each axis to fill size [x, y, z] exactly; :height scales evenly
    # to size's height, keeping the model's proportions; :none keeps the
    # model's own size (size should then be that size, for bounds). material
    # only colors it in reports; SketchUp keeps the model's own materials.
    def self.model(name:, file:, object:, size:, tag:, fit: :stretch, material: :foliage, existing: false, role: nil)
      raise ArgumentError, "fit must be :stretch, :height or :none" unless %i[stretch height none].include?(fit)

      Part.new(name: name, shape: :model, size: size, material: material, tag: tag, existing: existing, role: role,
               source: { file: file, object: object, fit: fit })
    end

    # Where model files live, and whether one is there.
    def self.model_path(file)
      File.join(ROOT, "assets", "models", file)
    end

    def self.model_available?(file)
      File.exist?(model_path(file))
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
