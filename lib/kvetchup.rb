# Kvetchup: parametric backyard construction models.
#
# Everything under lib/ (except lib/sketchup/) and rules/ is plain Ruby with no
# SketchUp dependency, so it runs both inside SketchUp and from the terminal
# (bin/kv). All lengths are inches, which is also SketchUp's internal unit.
#
# Project and design files are evaluated inside the Kvetchup namespace (see
# eval_file), so they can say `Assembly`, `Lumber` or `Deck::Platform` directly
# and anything they define lands under Kvetchup:: rather than at the top level.

module Kvetchup
  ROOT = File.expand_path("..", __dir__) unless const_defined?(:ROOT)

  CORE_FILES = %w[
    lib/core/units.rb
    lib/core/env.rb
    lib/core/geometry.rb
    lib/core/tags.rb
    lib/textures/image.rb
    lib/textures/pavers.rb
    lib/textures/redwood_boards.rb
    lib/textures/lattice.rb
    lib/textures/redwood_grain.rb
    lib/textures/redwood_sanded.rb
    lib/textures.rb
    lib/materials.rb
    lib/lumber.rb
    lib/core/part.rb
    lib/core/assembly.rb
    lib/core/design.rb
    lib/parts/footing.rb
    lib/parts/block.rb
    lib/hardware.rb
    rules/span_tables.rb
    rules/low_decks.rb
    lib/reports/cut_list.rb
    lib/reports/checks.rb
  ].freeze

  class << self
    # Reload everything from disk, so edits show up without restarting SketchUp.
    def reload!
      quietly { load File.join(ROOT, "lib", "kvetchup.rb") }
    end

    def load_core!
      @loaded = {}
      quietly { CORE_FILES.each { |f| import(f) } }
    end

    # Load a file once per load cycle (a cycle starts at load_core!).
    def import(path, namespaced: false)
      path = File.expand_path(path, ROOT)
      @loaded ||= {}
      return false if @loaded[path]

      @loaded[path] = true
      namespaced ? eval_file(path) : load(path)
      true
    end

    # Make other projects' public designs available: `use :deck, :benches`
    # loads projects/deck/deck.rb and projects/benches/benches.rb.
    def use(*projects)
      projects.each do |name|
        path = File.join(ROOT, "projects", name.to_s, "#{name}.rb")
        raise LoadError, "No project entry file #{relative(path)}" unless File.file?(path)

        quietly { import(path, namespaced: true) }
      end
    end

    # Called by a design file to declare what it builds. The block gets an empty
    # Composition to place things into, or can just return a single assembly.
    # north: the direction of true north in the design's coordinates, e.g.
    # [-1, 0]; it orients the sun and adds midday shadow scenes.
    # iso_from: the direction the Iso scenes look from, e.g. [1, -1, 0.9].
    # location: where the site is, for sun angles: { city:, country:,
    # latitude:, longitude:, tz_offset: } (degrees, hours from UTC, standard time).
    # views: eye-level Render scenes, each { name:, eye: [x, y, z], target:
    # [x, y, z] } in the design's coordinates, optionally fov: (degrees).
    def design(name = nil, north: nil, iso_from: nil, location: nil, views: [], &block)
      raise ArgumentError, "design needs a block" unless block

      @pending_design = Design.new(name, block, north: north, iso_from: iso_from, location: location, views: views)
    end

    def load_design(path)
      path = resolve_design_path(path)
      @pending_design = nil
      quietly { eval_file(path) }
      design = @pending_design or raise "#{relative(path)} never called `design`"
      design.path = path
      design
    end

    # Accepts a path (absolute, relative to the cwd or to the repo) or the
    # shorthand "project/design" for projects/<project>/designs/<design>.rb.
    def resolve_design_path(arg)
      arg = arg.to_s
      candidates = [File.expand_path(arg), File.expand_path(arg, ROOT)]
      if (m = arg.match(%r{\A([\w-]+)/([\w-]+)\z}))
        candidates << File.join(ROOT, "projects", m[1], "designs", "#{m[2]}.rb")
      end
      found = candidates.flat_map { |c| [c, "#{c}.rb"] }.find { |c| File.file?(c) }
      found or raise ArgumentError, "Can't find design #{arg.inspect} (try project/design, e.g. deck/with_benches)"
    end

    def design_paths
      Dir.glob(File.join(ROOT, "projects", "*", "designs", "*.rb")).sort
    end

    def relative(path)
      path.sub("#{ROOT}/", "")
    end

    def quietly
      verbose = $VERBOSE
      $VERBOSE = nil # reloading redefines constants; that's expected
      yield
    ensure
      $VERBOSE = verbose
    end

    private

    def eval_file(path)
      module_eval(File.read(path, encoding: "UTF-8"), path, 1)
    end
  end
end

Kvetchup.load_core!
