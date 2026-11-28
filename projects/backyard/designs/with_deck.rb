# The site with the low deck in the southwest corner: square to the house,
# long side east-west, SETBACK in from the west fence and (at its nearest
# point) from the slanted south fence. Piers at grade, so the deck surface is
# one step up.

use :backyard, :deck

deck = Deck::LowPlatform.new(width: 12.ft, depth: 8.ft,border: :butt, border_rows: 2, border_overhang: 0)
west = Backyard::SETBACK
south = Backyard.south_edge_for_setback(west, west + deck.width)

views = Backyard::VIEWS + [
  { name: "Deck from Patio", eye: [6.ft, 20.ft, Backyard::EYE], target: [south - 3.5.ft, west + 6.ft, 0] },
]

design "Site with deck", north: Backyard::NORTH, location: Backyard::LOCATION, iso_from: [1.2, -1, 0.9],
                        views: views do |d|
  d.place Backyard::Site.new
  # The deck's x (its 12' side) runs east along the site's y; its front edge
  # faces south.
  placed = d.place deck, at: [south, west, 0], rotate: 90

  d.check "Setback" do
    corners = %i[top_front_left top_front_right top_back_left top_back_right].map { |a| placed.anchor(a) }
    nearest = corners.map { |c| Backyard.distance_to_fence([c.x, c.y]) }.min
    detail = "deck edge #{Units.ft_in(nearest)} from the nearest fence vs #{Units.ft_in(Backyard::SETBACK)} setback"
    nearest >= Backyard::SETBACK - 0.01 ? passed(detail) : failed(detail)
  end
end
