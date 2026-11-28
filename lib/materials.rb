module Kvetchup
  # species_group links a material to the rows of the span tables in rules/.
  # texture names a generated texture (see Textures); color is still what the
  # working scenes show, so keep it close to the texture's average.
  # grain: true means the texture's grain runs up the image, and the renderer
  # turns it to follow each piece's length (for lumber).
  module Materials
    TABLE = {
      pt_southern_pine: { label: "PT Southern Pine", color: [181, 160, 118], species_group: :southern_pine },
      pt_hem_fir: { label: "PT Hem-Fir", color: [176, 164, 130], species_group: :douglas_fir_larch_hem_fir_spf },
      redwood_decking: { label: "Redwood, untreated, sanded", color: [158, 82, 54], texture: :redwood_sanded, grain: true,
                         species_group: :redwood_cedar_ponderosa_red_pine },
      cedar: { label: "Western Red Cedar", color: [176, 112, 72], species_group: :redwood_cedar_ponderosa_red_pine },
      concrete: { label: "Concrete", color: [188, 188, 182] },
      steel: { label: "Galvanized steel", color: [158, 162, 166] },
      # Existing site context
      house: { label: "House", color: [222, 220, 214] },
      glass: { label: "Glass", color: [150, 182, 204] },
      door: { label: "Door", color: [92, 84, 76] },
      redwood: { label: "Redwood lumber (existing)", color: [170, 108, 76], texture: :redwood_grain, grain: true },
      fence: { label: "Redwood fence (existing)", color: [168, 106, 74], texture: :redwood_boards },
      lattice: { label: "Redwood lattice (existing)", color: [158, 104, 76], texture: :lattice },
      pavers: { label: "Pavers (existing)", color: [120, 116, 114], texture: :pavers },
      grass: { label: "Grass", color: [138, 168, 104] },
      bark: { label: "Bark", color: [101, 78, 58] },
      foliage: { label: "Foliage", color: [86, 122, 70] },
    }.freeze

    def self.[](key)
      TABLE.fetch(key) { raise KeyError, "Unknown material #{key.inspect}; known: #{TABLE.keys.join(', ')}" }
    end

    def self.label(key)
      self[key][:label]
    end

    def self.texture(key)
      self[key][:texture]
    end

    def self.species_group(key)
      self[key][:species_group]
    end
  end
end
