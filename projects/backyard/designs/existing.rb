# The site as it is today: house, fence and yard. Other designs start from
# Backyard::Site and place new work onto it.

use :backyard

design "Existing site", north: Backyard::NORTH, location: Backyard::LOCATION, iso_from: [1.2, -1, 0.9],
                       views: Backyard::VIEWS do
  Backyard::Site.new
end
