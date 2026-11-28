module Kvetchup
  # Connector hardware: catalog data, and placement as either the maker's 3D
  # model (when its file is in assets/models) or a placeholder block at the
  # connector's overall size. Values are copied from the manufacturer's pages
  # cited in each entry; confirm against the current catalog before buying.
  #
  # Orientation: every connector has a "facing", the direction the member it
  # holds runs away from it: for a hanger, the joist running out from the
  # beam face; for a beam base, along the beam.
  module Hardware
    HEADINGS = { plus_x: 0.0, plus_y: 90.0, minus_x: 180.0, minus_y: 270.0 }.freeze

    # dims: the catalog's W x L (or B) x H, inches. box: placeholder size as
    # [across, along the facing, up]. model: the 3D file, its own size and
    # which way it faces in its own axes (read off `bin/kv sketchup inspect`'s
    # plates: a hanger's nailing flanges are the plate at one end, and the
    # joist runs away from it); stand_in: true when the file is a similar
    # product used only for looks.
    CATALOG = {
      "ABA24-2Z" => {
        description: "Simpson ABA adjustable post base, double 2x, 1\" standoff, ZMAX",
        dims: { w: 3.125, l: 3.375, h: 3.125 },
        box: [3.125, 3.375, 3.125],
        fasteners: "1/2\" anchor into the pier; 6 × 0.148\" × 3\" nails or 6 × SD9112 into the beam",
        source: "https://www.strongtie.com/retrofitpostbases_postbases/aba_base/p/aba",
        standoff: 1.0,
        model: { file: "simpson-aba44z.skp", object: nil, size: [3.52, 3.86, 3.06], faces: :plus_x, stand_in: true },
      },
      "LUS26Z" => {
        description: "Simpson LUS face-mount joist hanger, 2x6, ZMAX",
        dims: { w: 1.5625, b: 1.75, h: 4.75 },
        box: [1.6875, 1.75, 4.75],
        fasteners: "per Simpson's LUS26Z table",
        source: "https://www.strongtie.com/facemounthangersssl_solidsawnlumberconnector/lus_hanger/p/lus",
        model: { file: "simpson-lus26.skp", object: nil, size: [3.69, 2.06, 4.81], faces: :minus_y },
      },
      "LUS26-2Z" => {
        description: "Simpson LUS face-mount joist hanger, double 2x6, ZMAX",
        dims: { w: 3.125, b: 2.0, h: 4.875 },
        box: [3.25, 2.0, 4.875],
        fasteners: "per Simpson's LUS26-2Z table",
        source: "https://www.strongtie.com/facemounthangersssl_solidsawnlumberconnector/lus_hanger/p/lus",
      },
      "LUC26Z" => {
        description: "Simpson LUC concealed-flange joist hanger, 2x6, ZMAX",
        dims: { w: 1.5625, b: 1.75, h: 4.75 },
        box: [1.6875, 1.75, 4.75],
        fasteners: "per Simpson's LUC26Z table",
        source: "https://www.strongtie.com/resources/product-installers-guide/lucz-installation",
        model: { file: "simpson-luc26z.skp", object: nil, size: [1.92, 1.65, 4.75], faces: :plus_x },
      },
    }.freeze

    class << self
      def [](model)
        CATALOG.fetch(model) { raise KeyError, "Unknown hardware #{model.inspect}; known: #{CATALOG.keys.join(', ')}" }
      end

      # Add one connector to assembly. at: a point on its base, either its
      # center or (from_face: true) the middle of the face it bears against,
      # with the connector extending away from there in the facing direction.
      def add(assembly, model_no, at:, facing:, from_face: false)
        info = self[model_no]
        heading = HEADINGS.fetch(facing)
        file = info[:model] && info[:model][:file]
        if file && Parts.model_available?(file)
          m = info[:model]
          along = %i[plus_y minus_y].include?(m[:faces]) ? m[:size][1] : m[:size][0]
          center = from_face ? step(at, heading, along / 2) : at
          part = Parts.model(name: model_no, file: file, object: m[:object], size: m[:size], fit: :none,
                             material: :steel, tag: Tags::HARDWARE, role: :hardware)
          assembly.add part, at: center, rotate: heading - HEADINGS.fetch(m[:faces])
        else
          across, along, up = info[:box]
          center = from_face ? step(at, heading, along / 2) : at
          # The block's corner sits half its size back from the center, turned
          # with it (the block's own "along" is +y).
          corner = step(step(center, heading, -along / 2), heading - 90, -across / 2)
          part = Parts.block(name: model_no, size: [across, along, up], material: :steel, tag: Tags::HARDWARE,
                             role: :hardware)
          assembly.add part, at: corner, rotate: heading - 90
        end
      end

      private

      def step(point, heading, distance)
        rad = heading * Math::PI / 180
        [point[0] + distance * Math.cos(rad), point[1] + distance * Math.sin(rad), point[2]]
      end
    end
  end
end
