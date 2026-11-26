module Kvetchup
  # SketchUp tag (layer) names. Every part carries one; the component instances
  # that hold parts stay untagged, so these tags alone control visibility.
  module Tags
    FOOTINGS = "Footings".freeze
    FRAMING = "Framing".freeze
    DECKING = "Decking".freeze
    FURNITURE = "Furniture".freeze
    # Existing site context
    HOUSE = "House".freeze
    FENCE = "Fence".freeze
    GROUND = "Ground".freeze
    PATIO = "Patio".freeze
    TREES = "Trees".freeze
  end
end
