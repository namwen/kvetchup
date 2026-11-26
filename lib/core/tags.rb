module Kvetchup
  # SketchUp tag (layer) names. Every part carries one; the component instances
  # that hold parts stay untagged, so these tags alone control visibility.
  module Tags
    FOOTINGS = "Footings".freeze
    FRAMING = "Framing".freeze
    DECKING = "Decking".freeze
    FURNITURE = "Furniture".freeze
  end
end
