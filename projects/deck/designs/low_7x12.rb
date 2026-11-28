# The backyard deck: 7' x 12', one step above grade, freestanding. The long
# side runs east-west once it's placed on the site.
#
# Decking layout (compare them all in designs/layouts.rb):
#   border:      :mitered, :butt or :none
#   border_rows: boards deep the border is (2 for a double border)
#   field_angle: 0 runs the field boards the long way; 45 is diagonal
#                (diagonal needs joist_spacing: 12.inch)

use :deck

design "Low deck 7 × 12" do
  Deck::LowPlatform.new(width: 12.ft, depth: 8.ft, border: :mitered, field_angle: 0)
end
