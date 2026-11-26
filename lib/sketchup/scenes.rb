# Standard scenes, created on every build with the same names so LayOut
# viewports that reference them keep working after a rebuild. SketchUp only.
#
# Two display styles: the working scenes use flat colors with crisp edges,
# which read clearly while you change things; the Render scenes turn on
# textures (and the materials' roughness and relief maps), drop the edge
# lines and add ambient occlusion and sun.

module Kvetchup
  module Scenes
    WORKING_STYLE = "Kvetchup Working"
    RENDER_STYLE = "Kvetchup Render"

    STYLE_OPTIONS = {
      WORKING_STYLE => {
        "Texture" => false, "EdgeDisplayMode" => 1, "DrawSilhouettes" => true, "AmbientOcclusion" => false,
      },
      RENDER_STYLE => {
        "Texture" => true, "EdgeDisplayMode" => 0, "DrawSilhouettes" => false,
        "AmbientOcclusion" => true, "AmbientOcclusionIntensity" => 0.5, "AmbientOcclusionDistance" => 24.0,
      },
    }.freeze

    # A late-spring evening: low warm sun, long shadows.
    RENDER_SUN = [5, 15, 17].freeze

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
      { name: "Render Iso", view: :iso, style: RENDER_STYLE, sun: RENDER_SUN },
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
    # Field of view for eye-level cameras, degrees.
    EYE_FOV = 60.0
    # Render scenes keep this frame (width / height) whatever shape the
    # window is, so their images come out the same every time.
    RENDER_ASPECT = 1.5

    class << self
      def create(model, design)
        model.options["PageOptions"]["ShowTransition"] = false
        bounds = model.bounds
        return if bounds.empty?

        styles = STYLE_OPTIONS.keys.map { |name| [name, style(model, name)] }.to_h
        specs = SPECS + design.views.map { |v| { name: "Render #{v[:name]}", eye: v, style: RENDER_STYLE, sun: RENDER_SUN } }
        shadows = model.shadow_info
        specs.each do |spec|
          next if spec[:needs] && model.layers[spec[:needs]].nil?
          next if spec[:sun] && design.north.nil? && !spec[:style]

          model.styles.selected_style = styles.fetch(spec[:style] || WORKING_STYLE)
          hidden = (spec[:hide] || []) + swapped_out(model, spec[:style] || WORKING_STYLE)
          model.layers.each { |layer| layer.visible = !hidden.include?(layer.name) }
          sun = spec[:sun] && design.north
          if sun
            month, day, hour = spec[:sun]
            # SketchUp reads ShadowTime's UTC fields as local time at the model's location.
            shadows["ShadowTime"] = Time.utc(Time.now.year, month, day, hour)
          end
          shadows["DisplayShadows"] = !sun.nil?
          aspect = spec[:style] == RENDER_STYLE ? RENDER_ASPECT : 0.0
          if spec[:eye]
            aim_eye(model.active_view, spec[:eye], aspect)
          else
            aim(model.active_view, bounds, spec[:view], design, aspect)
          end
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

      # Working scenes hide the realistic stand-ins; Render scenes hide the
      # simple version instead, but only when a stand-in was actually built.
      def swapped_out(model, style)
        return Tags::RENDER_SWAPS.values if style == WORKING_STYLE

        Tags::RENDER_SWAPS.select { |_simple, render| model.layers[render] }.keys
      end

      # Find or make one of our styles and (re)apply its settings, so editing
      # STYLE_OPTIONS takes effect on the next build.
      def style(model, name)
        styles = model.styles
        found = styles[name]
        unless found
          found = styles.selected_style.duplicate
          found.name = name
        end
        styles.selected_style = found
        STYLE_OPTIONS.fetch(name).each { |key, value| model.rendering_options[key] = value }
        styles.update_selected_style
        found
      end

      # aspect 0.0 means "follow the window".
      def aim(view, bounds, kind, design, aspect)
        direction, up, perspective = VIEWS.fetch(kind)
        direction = design.iso_from if kind == :iso && design.iso_from
        offset = Geom::Vector3d.new(*direction)
        offset.length = bounds.diagonal * 2
        eye = bounds.center.offset(offset)
        camera = Sketchup::Camera.new(eye, bounds.center, Geom::Vector3d.new(*up), perspective)
        camera.aspect_ratio = aspect
        view.camera = camera
        view.zoom_extents
        view.zoom(MARGIN_ZOOM)
      end

      def aim_eye(view, spec, aspect)
        camera = Sketchup::Camera.new(Geom::Point3d.new(*spec[:eye]), Geom::Point3d.new(*spec[:target]), Z_AXIS, true)
        camera.aspect_ratio = aspect
        camera.fov = spec[:fov] || EYE_FOV
        view.camera = camera
      end
    end
  end
end
