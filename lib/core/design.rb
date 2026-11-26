module Kvetchup
  # What a file in projects/<project>/designs/ declares by calling `design`.
  # Building is lazy, so listing designs is cheap.
  class Design
    attr_accessor :path

    def initialize(name, block)
      @name = name
      @block = block
    end

    def relative_path
      Kvetchup.relative(path)
    end

    def project
      relative_path.split("/")[1]
    end

    def slug
      File.basename(path, ".rb")
    end

    # "deck/with_benches", the shorthand bin/kv accepts.
    def id
      "#{project}/#{slug}"
    end

    def name
      @name || slug.tr("_", " ").capitalize
    end

    def root
      @root ||= begin
        composition = Composition.new(name)
        result = @block.call(composition)
        composition.placements.empty? && result.is_a?(Assembly) ? result : composition
      end
    end

    # Generated output: the .skp, scene images and reports. Never edit by hand.
    def build_dir
      File.join(ROOT, "build", project, slug)
    end

    def skp_path
      File.join(build_dir, "#{slug}.skp")
    end
  end
end
