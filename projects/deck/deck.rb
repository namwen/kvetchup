# Decks other projects can place (Kvetchup.use :deck).
#
# Platform is a first version to prove the pipeline: a ledger-attached deck on a
# drop beam, posts and round pier footings. Railings, stairs, blocking, hardware
# and cantilevers come later.
#
# Local coordinates: x runs along the house, y = depth is the house side (the
# ledger), y = 0 is the front edge, z = 0 is grade.

module Deck
  class Platform < Assembly
    params width: 12.ft, depth: 10.ft, height: 30.inch,
           joist: "2x8", joist_spacing: 16.inch,
           beam: "2x10", beam_plies: 2,
           post: "6x6", max_post_spacing: 8.ft,
           decking: "5/4x6", decking_gap: 0.1875.inch,
           footing_diameter: 12.inch, footing_depth: 36.inch, footing_reveal: 2.inch,
           framing_material: :pt_southern_pine, decking_material: :pt_southern_pine

    def label
      "Deck #{Units.ft_in(width)} × #{Units.ft_in(depth)}"
    end

    def build
      j = Lumber[joist]
      b = Lumber[beam]
      pst = Lumber[post]
      joist_top = height - Lumber[decking].thickness
      joist_bottom = joist_top - j.width
      beam_bottom = joist_bottom - b.width
      post_height = beam_bottom - footing_reveal
      unless post_height.positive?
        raise ArgumentError, "#{label}: #{Units.ft_in(height)} is too low for a drop beam on posts"
      end

      add frame(j, width, :x, "Ledger", :ledger), at: [0, depth - j.thickness, joist_bottom]
      add frame(j, width, :x, "Rim joist", :rim), at: [0, 0, joist_bottom]
      joist_xs.each { |x| add frame(j, joist_length, :y, "Joist", :joist), at: [x, j.thickness, joist_bottom] }

      beam_plies.times { |i| add frame(b, width, :x, "Beam ply", :beam), at: [0, i * b.thickness, beam_bottom] }
      post_xs.each do |cx|
        add frame(pst, post_height, :z, "Post", :post), at: [cx - pst.thickness / 2, beam_center_y - pst.width / 2, footing_reveal]
        add Parts.footing(diameter: footing_diameter, depth: footing_depth), at: [cx, beam_center_y, footing_reveal - footing_depth]
      end

      add_decking(joist_top)
      add_anchors
      add_checks
    end

    # Left edges of the joists: both end joists plus interior joists on center
    # from the left end.
    def joist_xs
      t = Lumber[joist].thickness
      xs = [0.0]
      k = 1
      while k * joist_spacing + t / 2 <= width - t
        xs << k * joist_spacing - t / 2
        k += 1
      end
      xs << width - t
    end

    def joist_length
      depth - 2 * Lumber[joist].thickness
    end

    # From the face of the ledger to the beam centerline.
    def joist_span
      depth - Lumber[joist].thickness - beam_center_y
    end

    def beam_center_y
      beam_plies * Lumber[beam].thickness / 2
    end

    def post_xs
      half = Lumber[post].thickness / 2
      (0..post_spans).map { |i| half + i * (width - 2 * half) / post_spans }
    end

    def post_spacing
      (width - Lumber[post].thickness) / post_spans
    end

    private

    def post_spans
      (width.to_f / max_post_spacing.to_f).ceil
    end

    def frame(stock, length, axis, name, role)
      Lumber.board(stock, length, axis: axis, name: name, material: framing_material, tag: Tags::FRAMING, role: role)
    end

    # Boards run along x, starting with a full board at the front edge; the
    # last row at the house is ripped to fit.
    def add_decking(z)
      dk = Lumber[decking]
      pitch = dk.width + decking_gap
      y = 0.0
      while depth - y >= 0.25
        w = [dk.width, depth - y].min
        ripped = w < dk.width
        add Lumber.board(dk, width, axis: :x, edge_up: false, rip: (w if ripped),
                         name: ripped ? "Decking (ripped)" : "Decking",
                         material: decking_material, tag: Tags::DECKING, role: :decking),
            at: [0, y, z]
        y += pitch
      end
    end

    def add_anchors
      top = height
      anchor :top_center, [width / 2, depth / 2, top]
      anchor :top_back_center, [width / 2, depth, top]
      anchor :top_front_center, [width / 2, 0, top]
      anchor :top_left_center, [0, depth / 2, top]
      anchor :top_right_center, [width, depth / 2, top]
      anchor :top_back_left, [0, depth, top]
      anchor :top_back_right, [width, depth, top]
      anchor :top_front_left, [0, 0, top]
      anchor :top_front_right, [width, 0, top]
    end

    def add_checks
      check "Joist span" do
        entry = Rules::JoistSpans.lookup(species_group: Materials.species_group(framing_material),
                                         size: joist, spacing: joist_spacing)
        if entry.nil?
          warning "No span-table entry for #{joist} #{Materials.label(framing_material)} at #{Units.inches(joist_spacing)} o.c."
        else
          detail = "#{Units.ft_in(joist_span)} span vs #{Units.ft_in(entry.max_span)} allowed " \
                   "(#{joist} at #{Units.inches(entry.spacing)} o.c.; #{Rules::JoistSpans.citation})"
          joist_span <= entry.max_span ? passed(detail) : failed(detail)
        end
      end

      check "Beam span" do
        warning "Posts are #{Units.ft_in(post_spacing)} apart; beam spans aren't checked yet (no beam table in rules/)"
      end
    end
  end
end
