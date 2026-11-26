# Turns a design's assembly tree into SketchUp geometry. SketchUp only.
#
# Every part and every assembly becomes a component definition, shared between
# identical copies. Parts get a material and a tag on their instance; assembly
# instances stay untagged so the part tags control visibility.

require "fileutils"

module Kvetchup
  module SketchUpRenderer
    CYLINDER_SEGMENTS = 24
    IMAGE_SIZE = { width: 1600, height: 1000 }.freeze

    class << self
      def build(design, model)
        model.start_operation("Kvetchup: build #{design.name}", true)
        clear(model)
        @definitions = {}
        root = design.root
        top = root.is_a?(Composition) ? root.placements : [Placement.new(root, Transform::IDENTITY)]
        top.each { |placement| place(model, model.entities, placement) }
        model.set_attribute("kvetchup", "design", design.relative_path)
        model.set_attribute("kvetchup", "built_at", Time.now.to_s)
        Scenes.create(model)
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
        paths = model.pages.to_a.each_with_index.map do |page, i|
          Scenes.show(model, page)
          path = File.join(dir, format("%02d-%s.png", i + 1, page.name.downcase.gsub(/[^a-z0-9]+/, "-")))
          view.write_image(IMAGE_SIZE.merge(filename: path, antialias: true, transparent: false))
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

      def place(model, entities, placement)
        item = placement.item
        instance = entities.add_instance(definition(model, item), Geom::Transformation.new(placement.transform.to_a))
        if item.is_a?(Part)
          instance.material = material(model, item.material)
          instance.layer = tag(model, item.tag)
        end
        instance
      end

      def definition(model, item)
        @definitions[item.definition_key] ||= begin
          defn = model.definitions.add(item.label)
          if item.is_a?(Part)
            draw(defn.entities, item)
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
        face =
          case part.shape
          when :box then entities.add_face([0, 0, 0], [x, 0, 0], [x, y, 0], [0, y, 0])
          when :cylinder then entities.add_face(entities.add_circle([0, 0, 0], [0, 0, 1], x / 2, CYLINDER_SEGMENTS))
          else raise ArgumentError, "Can't draw shape #{part.shape.inspect}"
          end
        face.reverse! if face.normal.z.negative?
        face.pushpull(z)
      end

      def material(model, key)
        info = Materials[key]
        model.materials[info[:label]] || model.materials.add(info[:label]).tap { |m| m.color = Sketchup::Color.new(*info[:color]) }
      end

      def tag(model, name)
        model.layers[name] || model.layers.add(name)
      end
    end
  end
end
