module Kvetchup
  module Parts
    # Round pier footing; local origin at the center of its base.
    def self.footing(diameter:, depth:, material: :concrete)
      Part.new(name: "Footing Ø#{Units.inches(diameter)} × #{Units.inches(depth)}", shape: :cylinder,
               size: [diameter, diameter, depth], material: material, tag: Tags::FOOTINGS, role: :footing)
    end
  end
end
