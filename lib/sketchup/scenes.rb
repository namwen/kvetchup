# Standard scenes, created on every build with the same names so LayOut
# viewports that reference them keep working after a rebuild. SketchUp only.

module Kvetchup
  module Scenes
    SPECS = [
      { name: "Iso", view: :iso },
      { name: "Plan", view: :top },
      { name: "Front", view: :front },
      { name: "Right", view: :right },
      { name: "Framing Plan", view: :top, hide: [Tags::DECKING, Tags::FURNITURE], needs: Tags::FRAMING },
      { name: "Framing Iso", view: :iso, hide: [Tags::DECKING, Tags::FURNITURE], needs: Tags::FRAMING },
    ].freeze

    # Direction from the target to the eye, the camera's up, and perspective.
    VIEWS = {
      iso: [[-1.0, -1.3, 0.9], [0, 0, 1], true],
      top: [[0, 0, 1], [0, 1, 0], false],
      front: [[0, -1, 0], [0, 0, 1], false],
      right: [[1, 0, 0], [0, 0, 1], false],
    }.freeze

    class << self
      def create(model)
        model.options["PageOptions"]["ShowTransition"] = false
        bounds = model.bounds
        return if bounds.empty?

        SPECS.each do |spec|
          next if spec[:needs] && model.layers[spec[:needs]].nil?

          hidden = spec[:hide] || []
          model.layers.each { |layer| layer.visible = !hidden.include?(layer.name) }
          aim(model.active_view, bounds, spec[:view])
          model.pages.add(spec[:name])
        end
        model.layers.each { |layer| layer.visible = true }
        show(model, model.pages[0])
      end

      # Apply a scene immediately (no transition), e.g. before writing an image.
      def show(model, page)
        hidden = page.layers || []
        model.layers.each { |layer| layer.visible = !hidden.include?(layer) }
        model.active_view.camera = page.camera
        model.pages.selected_page = page
        model.active_view.invalidate
      end

      private

      def aim(view, bounds, kind)
        direction, up, perspective = VIEWS.fetch(kind)
        offset = Geom::Vector3d.new(*direction)
        offset.length = bounds.diagonal * 2
        eye = bounds.center.offset(offset)
        view.camera = Sketchup::Camera.new(eye, bounds.center, Geom::Vector3d.new(*up), perspective)
        view.zoom_extents
      end
    end
  end
end
