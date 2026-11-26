# The SketchUp side of Kvetchup: the Extensions › Kvetchup menu, rebuilds,
# auto-rebuild on file changes, and the request bridge `bin/kv sketchup` uses.
# Loaded at startup by the loader `bin/kv install-plugin` puts in SketchUp's
# Plugins folder. Loading this file again (Kvetchup › Reload Kvetchup) is safe.

require "json"
require "fileutils"

module Kvetchup
  ROOT = File.expand_path("../..", __dir__) unless const_defined?(:ROOT)

  module Plugin
    SKETCHUP_FILES = %w[lib/sketchup/renderer.rb lib/sketchup/scenes.rb].freeze
    REQUESTS_DIR = File.join(ROOT, "build", "requests")
    POLL_SECONDS = 1.0

    class << self
      def setup
        reload!
        add_menu unless @menu_added
        @menu_added = true
        @timer ||= UI.start_timer(POLL_SECONDS, true) { tick }
        puts "Kvetchup loaded from #{ROOT}"
      end

      def reload!
        Kvetchup.respond_to?(:reload!) ? Kvetchup.reload! : load(File.join(ROOT, "lib", "kvetchup.rb"))
        Kvetchup.quietly { SKETCHUP_FILES.each { |f| load File.join(ROOT, f) } }
      end

      # Build a design into SketchUp, save it to the design's build folder and
      # write its reports there. Returns a summary hash, or nil if cancelled.
      def build(path, images: false, interactive: true)
        reload!
        design = Kvetchup.load_design(path)
        model = target_model(design, interactive) or return nil

        SketchUpRenderer.build(design, model)
        FileUtils.mkdir_p(design.build_dir)
        model.save(design.skp_path)
        image_paths = images ? SketchUpRenderer.export_images(design, model) : []
        reports = Reports.write_all(design)
        @last_design = design.path

        results = design.root.check_results
        puts "Kvetchup: built #{design.id} → #{design.skp_path}"
        puts Reports::Checks.to_text(results)
        if interactive && Reports::Checks.failed?(results)
          UI.messagebox("#{design.name} built, but some checks failed:\n\n#{Reports::Checks.to_text(results)}")
        end

        { "ok" => true, "design" => design.id, "skp" => design.skp_path, "images" => image_paths, "reports" => reports,
          "checks" => results.map { |r| { "name" => r.name, "status" => r.status.to_s, "message" => r.message, "path" => r.path } } }
      end

      private

      def add_menu
        menu = UI.menu("Extensions").add_submenu("Kvetchup")
        menu.add_item("Build Design…") { safely { pick_and_build } }
        menu.add_item("Rebuild") { safely { rebuild } }
        menu.add_item("Rebuild and Export Images") { safely { rebuild(images: true) } }
        watch = menu.add_item("Auto-Rebuild When Files Change") { toggle_watch }
        menu.set_validation_proc(watch) { @watching ? MF_CHECKED : MF_UNCHECKED }
        menu.add_separator
        menu.add_item("Open Build Folder") { open_build_folder }
        menu.add_item("Reload Kvetchup") { safely { load File.join(ROOT, "lib", "sketchup", "plugin.rb") } }
      end

      def pick_and_build
        path = UI.openpanel("Choose a design", File.join(ROOT, "projects"), "Designs|*.rb||")
        build(path) if path
      end

      # Rebuild whatever was built last, or the design the open model came from.
      def rebuild(images: false, interactive: true)
        path = @last_design || current_model_design
        return path ? build(path, images: images, interactive: interactive) : (interactive ? pick_and_build : nil)
      end

      def current_model_design
        relative = Sketchup.active_model.get_attribute("kvetchup", "design")
        relative && File.join(ROOT, relative)
      end

      # Reuse the open window when it already holds this design (or is empty or
      # another Kvetchup build); otherwise open the design's saved build or a new
      # window. Never clears a model that wasn't made by Kvetchup.
      def target_model(design, interactive)
        model = Sketchup.active_model
        current = model.get_attribute("kvetchup", "design")
        return model if current == design.relative_path

        if File.exist?(design.skp_path)
          Sketchup.open_file(design.skp_path)
          return Sketchup.active_model
        end
        return model if current || (model.entities.length.zero? && model.path.empty?)

        if interactive
          answer = UI.messagebox("The open model wasn't made by Kvetchup, so #{design.name} will open in a new window.", MB_OKCANCEL)
          return nil unless answer == IDOK
        end
        Sketchup.file_new
        Sketchup.active_model
      end

      def open_build_folder
        path = @last_design || current_model_design
        dir = path ? Kvetchup.load_design(path).build_dir : File.join(ROOT, "build")
        FileUtils.mkdir_p(dir)
        UI.openURL("file://#{dir}")
      end

      def toggle_watch
        @watching = !@watching
        @stamp = source_stamp
        puts "Kvetchup auto-rebuild #{@watching ? 'on' : 'off'}"
      end

      def source_stamp
        Dir.glob(File.join(ROOT, "{lib,rules,projects}", "**", "*.rb")).map { |f| File.mtime(f) }.max
      end

      def tick
        return if @busy

        @busy = true
        process_requests
        watch_for_changes if @watching
      ensure
        @busy = false
      end

      def watch_for_changes
        stamp = source_stamp
        return if stamp == @stamp

        @stamp = stamp
        safely(interactive: false) { rebuild(interactive: false) }
      end

      # bin/kv drops NAME.request.json into build/requests; we answer with
      # NAME.response.json. Both sides write to a temp file and rename it, so
      # neither ever reads a half-written file.
      def process_requests
        Dir.glob(File.join(REQUESTS_DIR, "*.request.json")).sort.each do |file|
          id = File.basename(file, ".request.json")
          request = begin
            JSON.parse(File.read(file))
          rescue JSON::ParserError
            {}
          end
          File.delete(file)
          response = begin
            handle(request)
          rescue StandardError, ScriptError => e
            { "ok" => false, "error" => "#{e.class}: #{e.message}", "backtrace" => e.backtrace.first(15) }
          end
          tmp = File.join(REQUESTS_DIR, "#{id}.tmp")
          File.write(tmp, JSON.pretty_generate(response))
          File.rename(tmp, File.join(REQUESTS_DIR, "#{id}.response.json"))
        end
      end

      def handle(request)
        case request["action"]
        when "ping"
          { "ok" => true, "sketchup" => Sketchup.version, "ruby" => RUBY_VERSION, "root" => ROOT }
        when "info"
          info
        when "build"
          build(request.fetch("design"), images: request.fetch("images", true), interactive: false) ||
            { "ok" => false, "error" => "Build cancelled" }
        else
          { "ok" => false, "error" => "Unknown action #{request['action'].inspect}" }
        end
      end

      # Read-only facts about the open model, for debugging display settings.
      def info
        model = Sketchup.active_model
        options = {}
        model.rendering_options.each_pair { |key, value| options[key] = value.is_a?(Sketchup::Color) ? value.to_a : value }
        {
          "ok" => true,
          "sketchup" => Sketchup.version,
          "rendering_options" => options,
          "styles" => model.styles.map(&:name),
          "selected_style" => model.styles.selected_style&.name,
          "pages" => model.pages.map { |page| { "name" => page.name, "style" => page.style&.name } },
        }
      end

      def safely(interactive: true)
        yield
      rescue StandardError, ScriptError => e
        puts "Kvetchup error: #{e.class}: #{e.message}\n  #{e.backtrace.first(10).join("\n  ")}"
        UI.messagebox("Kvetchup: #{e.message}\n\nDetails are in the Ruby Console.") if interactive
      end
    end
  end
end

Kvetchup::Plugin.setup
