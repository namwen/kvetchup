module Kvetchup
  # species_group links a material to the rows of the span tables in rules/.
  module Materials
    TABLE = {
      pt_southern_pine: { label: "PT Southern Pine", color: [181, 160, 118], species_group: :southern_pine },
      pt_hem_fir: { label: "PT Hem-Fir", color: [176, 164, 130], species_group: :douglas_fir_larch_hem_fir_spf },
      cedar: { label: "Western Red Cedar", color: [176, 112, 72], species_group: :redwood_cedar_ponderosa_red_pine },
      concrete: { label: "Concrete", color: [188, 188, 182] },
    }.freeze

    def self.[](key)
      TABLE.fetch(key) { raise KeyError, "Unknown material #{key.inspect}; known: #{TABLE.keys.join(', ')}" }
    end

    def self.label(key)
      self[key][:label]
    end

    def self.species_group(key)
      self[key][:species_group]
    end
  end
end
