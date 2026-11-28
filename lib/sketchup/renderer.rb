# Turns a design's assembly tree into SketchUp geometry. SketchUp only.
#
# Every part and every assembly becomes a component definition, shared between
# identical copies. Parts get a material and a tag on their instance; assembly
# instances stay untagged so the part tags control visibility.

require "fileutils"

module Kvetchup
  module SketchUpRenderer
    CYLINDER_SEGMENTS = 24
    IMAGE_WIDTH = 1600

    class << self
      def build(design, model)
        model.start_operation("Kvetchup: build #{design.name}", true)
        clear(model)
        @definitions = {}
        @model_files = {}
        root = design.root
        top = root.is_a?(Composition) ? root.placements : [Placement.new(root, Transform::IDENTITY)]
        top.each { |placement| place(model, model.entities, placement) }
        drop_model_files(model)
        model.set_attribute("kvetchup", "design", design.relative_path)
        model.set_attribute("kvetchup", "built_at", Time.now.to_s)
        set_north(model, design.north)
        set_location(model, design.location)
        Scenes.create(model, design)
        model.commit_operation
      rescue StandardError
        model.abort_operation
        raise
      end

      # One PNG per scene, in the design's build folder. Returns the paths.
      def export_images(design, model)
        dir = File.join(design.build_dir, "images")
        FileUtils.mkdir_p(dir)
        Dir.glob(File.join(dir, "*.png")).each { |f| File.delete(f) }
        view = model.active_view
        # Match the window's shape: scenes are zoomed to fit the window, so an
        # image with a different aspect ratio would crop them.
        window = view.vpwidth.to_f / view.vpheight
        paths = model.pages.to_a.each_with_index.map do |page, i|
          Scenes.show(model, page)
          # Scenes with a fixed frame (the Render ones) keep it.
          aspect = page.camera.aspect_ratio.positive? ? page.camera.aspect_ratio : window
          size = { width: IMAGE_WIDTH, height: (IMAGE_WIDTH / aspect).round }
          path = File.join(dir, format("%02d-%s.png", i + 1, page.name.downcase.gsub(/[^a-z0-9]+/, "-")))
          view.write_image(size.merge(filename: path, antialias: true, transparent: false))
          path
        end
        Scenes.show(model, model.pages[0]) if model.pages.size.positive?
        paths
      end

      private

      def clear(model)
        model.pages.to_a.reverse_each { |page| model.pages.erase(page) }
        model.entities.clear!
        model.definitions.purge_unused
        model.materials.purge_unused
        model.layers.purge_unused
      end

      # Geo-location for the sun. Without it SketchUp uses its default (Boulder, CO).
      def set_location(model, location)
        return unless location

        info = model.shadow_info
        info["City"] = location[:city]
        info["Country"] = location[:country]
        info["Latitude"] = location[:latitude]
        info["Longitude"] = location[:longitude]
        info["TZOffset"] = location[:tz_offset]
      end

      # SketchUp's NorthAngle is measured clockwise from the green (+y) axis.
      def set_north(model, north)
        return unless north

        model.shadow_info["NorthAngle"] = (Math.atan2(north[0], north[1]) * 180 / Math::PI) % 360
      end

      def place(model, entities, placement)
        item = placement.item
        instance = entities.add_instance(definition(model, item), Geom::Transformation.new(placement.transform.to_a))
        if item.is_a?(Part)
          instance.material = material(model, item.material) unless item.shape == :model
          instance.layer = tag(model, item.tag)
        end
        instance
      end

      def definition(model, item)
        @definitions[item.definition_key] ||= begin
          defn = model.definitions.add(item.label)
          if item.is_a?(Part) && item.shape == :model
            add_model(model, defn.entities, item)
          elsif item.is_a?(Part)
            draw(defn.entities, item)
            orient_grain(model, defn.entities, item) if Materials[item.material][:grain]
            if item.lumber?
              defn.set_attribute("kvetchup", "stock", item.stock.name)
              defn.set_attribute("kvetchup", "cut_length", item.cut_length)
            end
            defn.set_attribute("kvetchup", "role", item.role.to_s) if item.role
          else
            item.placements.each { |placement| place(model, defn.entities, placement) }
          end
          defn
        end
      end

      def draw(entities, part)
        x, y, z = part.size
        # Both sides of a sheet show the instance's material.
        return entities.add_face([0, 0, 0], [x, 0, 0], [x, 0, z], [0, 0, z]) if part.shape == :sheet

        face =
          case part.shape
          when :box then entities.add_face([0, 0, 0], [x, 0, 0], [x, y, 0], [0, y, 0])
          when :cylinder then entities.add_face(entities.add_circle([0, 0, 0], [0, 0, 1], x / 2, CYLINDER_SEGMENTS))
          when :prism then entities.add_face(part.profile.map { |px, py| [px, py, 0] })
          else raise ArgumentError, "Can't draw shape #{part.shape.inspect}"
          end
        face.reverse! if face.normal.z.negative?
        face.pushpull(z)
      end

      # Third-party models: load the file once per build, find the named
      # object in it, and place it scaled so its bounds fill the part's size,
      # base centered on the origin.
      def add_model(model, entities, part)
        file, object = part.source.values_at(:file, :object)
        loaded = @model_files[file] ||= model.definitions.load(Parts.model_path(file))
        if object
          source = loaded.entities.find { |e| e.respond_to?(:definition) && e.definition.name == object }
          raise ArgumentError, "#{file} has no object named #{object.inspect} (see bin/kv sketchup inspect)" unless source

          defn, placed, b = source.definition, source.transformation, source.bounds
        else
          defn, placed, b = loaded, Geom::Transformation.new, loaded.bounds
        end
        sx, sy, sz = part.size.zip([b.width, b.height, b.depth]).map { |want, have| want / have.to_f }
        sx = sy = sz if part.source[:fit] == :height
        sx = sy = sz = 1.0 if part.source[:fit] == :none
        fit = Geom::Transformation.translation([-b.center.x * sx, -b.center.y * sy, -b.min.z * sz]) *
              Geom::Transformation.scaling(sx, sy, sz)
        entities.add_instance(defn, fit * placed)
      end

      # The loaded files held every object in them; keep only what's placed,
      # so the saved model stays small.
      def drop_model_files(model)
        @model_files.each_value { |defn| model.definitions.remove(defn) if defn.instances.empty? }
        model.definitions.purge_unused
        model.materials.purge_unused
      end

      # Paint each long face with the part's material, its texture turned so
      # the grain (up the image) runs along the part's longest dimension.
      # End faces keep the default mapping.
      def orient_grain(model, entities, part)
        mat = material(model, part.material)
        width, height = Textures.generator(Materials[part.material][:texture])::SIZE
        long = Geom::Vector3d.new(*[0, 1, 2].map { |i| i == part.size.each_with_index.max[1] ? 1 : 0 })
        entities.grep(Sketchup::Face).each do |face|
          next if face.normal.parallel?(long)

          across = face.normal.cross(long)
          origin = face.vertices.first.position
          face.position_material(mat, [
            origin, Geom::Point3d.new(0, 0, 0),
            origin.offset(across, width), Geom::Point3d.new(1, 0, 0),
            origin.offset(long, height), Geom::Point3d.new(0, 1, 0),
          ], true)
        end
      end

      def material(model, key)
        info = Materials[key]
        existing = model.materials[info[:label]]
        return existing if existing

        mat = model.materials.add(info[:label])
        # Setting a color on a textured material would tint the texture, so
        # textured materials show their texture's average in untextured views.
        info[:texture] ? apply_texture(mat, info[:texture]) : mat.color = Sketchup::Color.new(*info[:color])
        mat
      end

      # Base color image at real-world size, plus roughness and normal maps
      # (SketchUp 2025+ physically based materials).
      def apply_texture(mat, name)
        maps = Textures.maps(name)
        mat.texture = maps[:color]
        mat.texture.size = maps[:size]
        return unless mat.respond_to?(:roughness_texture=)

        mat.roughness_texture = maps[:roughness]
        mat.roughness_enabled = true
        mat.normal_texture = maps[:normal]
        mat.normal_style = Sketchup::Material::NORMAL_STYLE_OPENGL
        mat.normal_enabled = true
      end

      def tag(model, name)
        model.layers[name] || model.layers.add(name)
      end
    end
  end
end
