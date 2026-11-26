# Benches: freestanding seating other projects can place (Kvetchup.use :benches).
#
# Local coordinates: x runs along the bench, the front (where you sit) is at y = 0
# facing -y, the back is at y = depth, and z = 0 is the floor it stands on.

module Benches
  class Slatted < Assembly
    params length: 6.ft, seat_height: 18.inch,
           slat: "2x6", slats: 3, slat_gap: 0.25.inch,
           leg: "4x4", apron: "2x4",
           end_overhang: 2.inch, leg_inset: 0.75.inch,
           material: :cedar

    def label
      "Slatted bench #{Units.ft_in(length)}"
    end

    def depth
      s = Lumber[slat]
      slats * s.width + (slats - 1) * slat_gap
    end

    def build
      s = Lumber[slat]
      l = Lumber[leg]
      a = Lumber[apron]
      seat_bottom = seat_height - s.thickness

      slats.times do |i|
        add board(s, length, "Seat slat", axis: :x, edge_up: false), at: [0, i * (s.width + slat_gap), seat_bottom]
      end

      leg_xs = [end_overhang, length - end_overhang - l.thickness]
      leg_ys = [leg_inset, depth - leg_inset - l.width]
      leg_xs.product(leg_ys).each { |x, y| add board(l, seat_bottom, "Leg", axis: :z), at: [x, y, 0] }

      # Aprons sit under the slats, centered on the legs, between their inner faces.
      apron_z = seat_bottom - a.width
      inner_x = leg_xs[0] + l.thickness
      leg_ys.each do |y|
        add board(a, leg_xs[1] - inner_x, "Long apron", axis: :x), at: [inner_x, y + (l.width - a.thickness) / 2, apron_z]
      end
      inner_y = leg_ys[0] + l.width
      leg_xs.each do |x|
        add board(a, leg_ys[1] - inner_y, "End apron", axis: :y), at: [x + (l.thickness - a.thickness) / 2, inner_y, apron_z]
      end

      anchor :front_center, [length / 2, 0, 0]
      anchor :back_center, [length / 2, depth, 0]
      anchor :center, [length / 2, depth / 2, 0]
      anchor :seat_top_center, [length / 2, depth / 2, seat_height]
    end

    private

    def board(stock, len, name, **opts)
      Lumber.board(stock, len, name: name, material: material, tag: Tags::FURNITURE, **opts)
    end
  end
end
