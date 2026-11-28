require "digest/md5"
require "fileutils"

module Kvetchup
  # Generated texture maps for materials that name one (see Materials). Images
  # are built on first use into build/textures; editing a generator changes
  # its fingerprint, so the next build makes fresh images.
  module Textures
    GENERATORS = {
      pavers: "Pavers",
      redwood_boards: "RedwoodBoards",
      lattice: "Lattice",
      redwood_grain: "RedwoodGrain",
      redwood_sanded: "RedwoodSanded",
    }.freeze
    SHARED_SOURCE = File.join(__dir__, "textures", "image.rb")

    class << self
      def names
        GENERATORS.keys
      end

      def generator(name)
        const_get(GENERATORS.fetch(name) { raise KeyError, "Unknown texture #{name.inspect}; known: #{names.join(', ')}" })
      end

      # { color:, normal:, roughness: } PNG paths, plus size: [w, h] in inches.
      def maps(name, dir: File.join(ROOT, "build", "textures"))
        gen = generator(name)
        stem = File.join(dir, "#{name}-#{fingerprint(gen)}")
        paths = { color: "#{stem}-color.png", normal: "#{stem}-normal.png", roughness: "#{stem}-roughness.png" }
        unless paths.values.all? { |p| File.exist?(p) }
          FileUtils.mkdir_p(dir)
          gen.generate.write(paths)
        end
        paths.merge(size: gen::SIZE)
      end

      private

      def fingerprint(gen)
        Digest::MD5.hexdigest(File.read(gen::SOURCE) + File.read(SHARED_SOURCE))[0, 10]
      end
    end
  end
end
