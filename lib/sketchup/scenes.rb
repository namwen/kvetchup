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
      # Only for designs that say where north is. Dates are the solstices;
      # 1 pm stands in for solar noon under daylight saving time.
      { name: "Sun Jun 21 1pm", view: :top, sun: [6, 21, 13] },
      { name: "Sun Dec 21 noon", view: :top, sun: [12, 21, 12] },
      { name: "Sun Jun 21 6pm", view: :iso, sun: [6, 21, 18] },
    ].freeze

    # Direction from the target to the eye, the camera's up, and perspective.
    VIEWS = {
      iso: [[-1.0, -1.3, 0.9], [0, 0, 1], true],
      top: [[0, 0, 1], [0, 1, 0], false],
      front: [[0, -1, 0], [0, 0, 1], false],
      right: [[1, 0, 0], [0, 0, 1], false],
    }.freeze

    # Zoom out a little after fitting so edges don't touch the frame.
    MARGIN_ZOOM = 0.9

    class << self
      def create(model, design)
        model.options["PageOptions"]["ShowTransition"] = false
        bounds = model.bounds
        return if bounds.empty?

        shadows = model.shadow_info
        SPECS.each do |spec|
          next if spec[:needs] && model.layers[spec[:needs]].nil?
          next if spec[:sun] && design.north.nil?

          hidden = spec[:hide] || []
          model.layers.each { |layer| layer.visible = !hidden.include?(layer.name) }
          if spec[:sun]
            month, day, hour = spec[:sun]
            # SketchUp reads ShadowTime's UTC fields as local time at the model's location.
            shadows["ShadowTime"] = Time.utc(Time.now.year, month, day, hour)
          end
          shadows["DisplayShadows"] = !spec[:sun].nil?
          aim(model.active_view, bounds, spec[:view], design)
          model.pages.add(spec[:name])
        end
        shadows["DisplayShadows"] = false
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

      def aim(view, bounds, kind, design)
        direction, up, perspective = VIEWS.fetch(kind)
        direction = design.iso_from if kind == :iso && design.iso_from
        offset = Geom::Vector3d.new(*direction)
        offset.length = bounds.diagonal * 2
        eye = bounds.center.offset(offset)
        view.camera = Sketchup::Camera.new(eye, bounds.center, Geom::Vector3d.new(*up), perspective)
        view.zoom_extents
        view.zoom(MARGIN_ZOOM)
      end
    end
  end
end
