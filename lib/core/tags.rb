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
    HARDWARE = "Hardware".freeze
    TREES = "Trees".freeze
    # Realistic stand-ins shown only in Render scenes; in those scenes they
    # replace the simple tag they're keyed by (see Scenes).
    TREES_RENDER = "Trees (render)".freeze
    RENDER_SWAPS = { TREES => TREES_RENDER }.freeze
  end
end
