# Decks other projects can place (Kvetchup.use :deck).
#
# Platform: a ledger-attached deck on a drop beam, posts and round pier
# footings. LowPlatform: a freestanding deck one step above grade, with flush
# beams on piers. Railings, stairs, blocking, hardware and cantilevers come
# later.
#
# Local coordinates: x runs along the deck's width (the long side for
# LowPlatform), y = 0 is the front edge, y = depth the back, z = 0 is grade.

module Deck
  # Layout both deck types share. Needs params width, depth, height, joist,
  # joist_spacing, decking, decking_gap and decking_material.
  module Layout
    # Left edges of the joists across a frame span wide: both end joists plus
    # interior joists on center from the left end.
    def joist_xs(span = width)
      t = Lumber[joist].thickness
      xs = [0.0]
      k = 1
      while k * joist_spacing + t / 2 <= span - t
        xs << k * joist_spacing - t / 2
        k += 1
      end
      xs << span - t
    end

    private

    # Boards run along x, starting with a full board at the front edge; the
    # last row at the back is ripped to fit.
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

    def joist_span_check(span)
      check "Joist span" do
        entry = Rules::JoistSpans.lookup(species_group: Materials.species_group(framing_material),
                                         size: joist, spacing: joist_spacing)
        if entry.nil?
          warning "No span-table entry for #{joist} #{Materials.label(framing_material)} at #{Units.inches(joist_spacing)} o.c."
        else
          detail = "#{Units.ft_in(span)} span vs #{Units.ft_in(entry.max_span)} allowed " \
                   "(#{joist} at #{Units.inches(entry.spacing)} o.c.; #{Rules::JoistSpans.citation})"
          span <= entry.max_span ? passed(detail) : failed(detail)
        end
      end
    end
  end

  class Platform < Assembly
    include Layout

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

    def add_checks
      joist_span_check(joist_span)

      check "Beam span" do
        warning "Posts are #{Units.ft_in(post_spacing)} apart; beam spans aren't checked yet (no beam table in rules/)"
      end
    end
  end

  # A freestanding deck one step above grade. To stay that low the beams are
  # flush: the same depth as the joists, along the front and back edges, with
  # the joists hung between them (joist hangers). The beams sit on standoff
  # bases set in concrete piers whose tops are at grade.
  #
  # Heights, from grade up: pier top, standoff, beam/joists, decking. height
  # is the finished surface; the pier tops follow from it.
  #
  # Decking layout, two knobs:
  # - border: :mitered (a picture frame of single boards, 45-degree miters at
  #   the corners), :butt (front and back borders run full length, the end
  #   borders butt between them) or :none (field boards run to the edge).
  #   border_rows: how many boards deep the border is (2 for a double
  #   border); each row is a ring of its own, gapped like the field.
  # - field_angle: degrees the field boards turn from running along x. 0 runs
  #   them the long way, across the joists; 45 is diagonal. Boards must cross
  #   the joists at 45 degrees or more, so it's limited to -45..45.
  # A fascia of the decking boards covers the framing on all four sides,
  # tucked under the border, which overhangs it by border_overhang; its
  # corners are mitered or butted to match the border. width and depth are
  # the decking's outside size; the framing sits inside the fascia.
  #
  # With a border, the end borders run parallel to the joists, so a doubled
  # joist under each seam at the ends (between border rows, and between the
  # border and the field) carries the boards on both sides. Angled field boards
  # also end at the front and back seams, so blocking between the joists
  # carries those ends. Hardware: a beam base on each pier,
  # a hanger at each joist end (concealed-flange at the end joists, whose
  # outer face is flush with the beam ends; double hangers at the doubled
  # joists).
  class LowPlatform < Assembly
    include Layout

    params width: 12.ft, depth: 7.ft, height: 7.5.inch,
           joist: "2x6", joist_spacing: 16.inch,
           beam: "2x6", beam_plies: 2, bearing: nil,
           max_footing_spacing: 6.ft, footing_inset: 12.inch,
           footing_diameter: 10.inch, footing_depth: 14.inch,
           decking: "5/4x6", decking_gap: 0.1875.inch, border_overhang: 0.75.inch,
           border: :mitered, border_rows: 1, field_angle: 0, title: nil,
           fascia: "5/4x6",
           framing_material: :pt_hem_fir, decking_material: :redwood_decking,
           beam_base: "ABA24-2Z", hanger: "LUS26Z", end_hanger: "LUC26Z", double_hanger: "LUS26-2Z"

    def label
      title || "Low deck #{Units.ft_in(width)} × #{Units.ft_in(depth)}"
    end

    def build
      j = Lumber[joist]
      b = Lumber[beam]
      raise ArgumentError, "#{label}: beam #{beam} must be at least as deep as joist #{joist}" if b.width < j.width
      unless BORDERS.include?(border)
        raise ArgumentError, "#{label}: border must be one of #{BORDERS.map(&:inspect).join(', ')} (got #{border.inspect})"
      end
      raise ArgumentError, "#{label}: border_rows must be 1 or more (got #{border_rows.inspect})" if border? && border_rows < 1

      beam_bottom = frame_top - b.width
      joist_bottom = frame_top - j.width
      o = frame_offset
      beam_plies.times do |i|
        add frame(b, frame_width, :x, "Beam ply", :beam), at: [o, o + i * b.thickness, beam_bottom]
        add frame(b, frame_width, :x, "Beam ply", :beam), at: [o, o + frame_depth - (i + 1) * b.thickness, beam_bottom]
      end
      joists.each do |x, plies|
        plies.times { |i| add frame(j, joist_length, :y, "Joist", :joist), at: [o + x + i * j.thickness, o + beam_width, joist_bottom] }
      end
      [beam_width / 2, frame_depth - beam_width / 2].each do |y|
        footing_xs.each do |x|
          add Parts.footing(diameter: footing_diameter, depth: footing_depth), at: [o + x, o + y, footing_top - footing_depth]
          Hardware.add(self, beam_base, at: [o + x, o + y, footing_top], facing: :plus_x)
        end
      end
      add_hangers(joist_bottom)
      add_seam_blocking(joist_bottom)

      add_fascia(beam_bottom)
      add_border
      add_field
      add_anchors
      add_checks
    end

    # --- Sizes -------------------------------------------------------------

    def frame_top
      height - Lumber[decking].thickness
    end

    # From the border's outside edge in to the framing.
    def frame_offset
      border_overhang + Lumber[fascia].thickness
    end

    def frame_width
      width - 2 * frame_offset
    end

    def frame_depth
      depth - 2 * frame_offset
    end

    # Gap between pier and beam: the beam base's standoff unless given.
    def standoff
      bearing || Hardware[beam_base].fetch(:standoff, 0.0)
    end

    # Top of the concrete piers, relative to grade.
    def footing_top
      frame_top - Lumber[beam].width - standoff
    end

    # Underside of the lowest framing, relative to grade.
    def framing_clearance
      frame_top - [Lumber[beam].width, Lumber[joist].width].max
    end

    def beam_width
      beam_plies * Lumber[beam].thickness
    end

    # Joists hang between the beams; that clear distance is also their span.
    def joist_length
      frame_depth - 2 * beam_width
    end

    BORDERS = %i[mitered butt none].freeze

    def border?
      border != :none
    end

    # The whole border, all rows and the gaps between them.
    def border_width
      return 0.0 unless border?

      border_rows * Lumber[decking].width + (border_rows - 1) * decking_gap
    end

    # From the decking's outside edge to the middle of each gap at the ends:
    # between border rows, then between the border and the field.
    def end_seams
      return [] unless border?

      pitch = Lumber[decking].width + decking_gap
      (1..border_rows).map { |k| k * pitch - decking_gap / 2 }
    end

    # Where the field boards start, in from the decking's outside edge.
    def field_start
      border? ? border_width + decking_gap : 0.0
    end

    # From the decking's outside edge to the middle of the border/field gap.
    def seam
      border_width + decking_gap / 2
    end

    # Field boards end at the front and back seams too (not just the ends).
    def angled_field?
      field_angle.abs > 1e-9
    end

    # [left edge in frame coordinates, plies]: the regular joists, plus (with
    # a border) a doubled joist centered under each seam at each end.
    # Interior joists that would overlap a doubled one are dropped; end
    # joists stay.
    def joists
      regular = joist_xs(frame_width)
      return regular.map { |x| [x, 1] } unless border?

      t = Lumber[joist].thickness
      doubled = end_seams.flat_map do |s|
        at = s - frame_offset
        [at - t, frame_width - at - t]
      end
      ends = [regular.first, regular.last]
      single = regular.reject { |x| !ends.include?(x) && doubled.any? { |d| x < d + 2 * t && x + t > d } }
      (single.map { |x| [x, 1] } + doubled.map { |x| [x, 2] }).sort
    end

    # Pier centers along each beam (frame coordinates): in from the ends by
    # footing_inset, then evenly spaced no more than max_footing_spacing apart.
    def footing_xs
      run = frame_width - 2 * footing_inset
      spans = [(run.to_f / max_footing_spacing.to_f).ceil, 1].max
      (0..spans).map { |i| footing_inset + i * run / spans }
    end

    def footing_spacing
      (frame_width - 2 * footing_inset) / (footing_xs.size - 1)
    end

    private

    def frame(stock, length, axis, name, role)
      Lumber.board(stock, length, axis: axis, name: name, material: framing_material, tag: Tags::FRAMING, role: role)
    end

    # --- Hardware ----------------------------------------------------------

    # One hanger at each end of each joist, against the beam face, its seat
    # just under the joist.
    SEAT = 0.0625

    def add_hangers(joist_bottom)
      t = Lumber[joist].thickness
      o = frame_offset
      list = joists
      list.each_with_index do |(x, plies), i|
        model = if plies > 1 then double_hanger
                elsif i.zero? || i == list.size - 1 then end_hanger
                else hanger
                end
        cx = o + x + plies * t / 2
        Hardware.add(self, model, at: [cx, o + beam_width, joist_bottom - SEAT], facing: :plus_y, from_face: true)
        Hardware.add(self, model, at: [cx, o + frame_depth - beam_width, joist_bottom - SEAT], facing: :minus_y,
                                  from_face: true)
      end
    end

    # --- Blocking ----------------------------------------------------------

    # With a border and angled field boards, the field boards end along the
    # front and back seams, just inside the beams: a row of joist-depth
    # blocks between the joists, centered on each seam, carries those ends.
    def add_seam_blocking(joist_bottom)
      return unless border? && angled_field?

      j = Lumber[joist]
      o = frame_offset
      list = joists
      [seam - o, frame_depth - (seam - o)].each do |y|
        list.each_cons(2) do |(x1, plies), (x2, _)|
          from = x1 + plies * j.thickness
          add frame(j, x2 - from, :x, "Seam blocking", :blocking), at: [o + from, o + y - j.thickness / 2, joist_bottom]
        end
      end
    end

    # --- Decking -----------------------------------------------------------

    # A board mitered 45 degrees at both ends, lying along x: its long
    # (outside) edge on y = 0 from x = 0 to length, its short edge band in.
    # Thickness is extruded up. Cut length is the long point.
    def mitered(stock, length, band, thick, name, role, tag)
      profile = [[0, 0], [length, 0], [length - band, band], [band, band]]
      Part.new(name: name, shape: :prism, profile: profile, size: [length, band, thick],
               material: decking_material, tag: tag, stock: Lumber[stock], cut_length: length, role: role)
    end

    # Four boards around a rectangle w x d whose outside corner is at (x0,
    # y0), band wide (in plan) and thick tall. Mitered: four trapezoids, long
    # edge outside. Butt: the front and back boards run the full w, the end
    # boards fit between them. edge_up: the board stands on edge (fascia).
    def frame_ring(joint, x0, y0, w, d, band, thick, z, stock, name, role, tag, edge_up: false)
      if joint == :mitered
        long = mitered(stock, w, band, thick, "#{name} (mitered)", role, tag)
        short = mitered(stock, d, band, thick, "#{name} (mitered)", role, tag)
        add long, at: [x0, y0, z]
        add long, at: [x0 + w, y0 + d, z], rotate: 180
        add short, at: [x0, y0 + d, z], rotate: -90
        add short, at: [x0 + w, y0, z], rotate: 90
      else
        # A rip to band in plan (border) or to thick in height (fascia).
        s = Lumber[stock]
        rip = edge_up ? (thick if thick < s.width - 1e-6) : (band if band < s.width - 1e-6)
        board = lambda do |length, axis|
          Lumber.board(s, length, axis: axis, edge_up: edge_up, rip: rip, name: name, material: decking_material,
                                  tag: tag, role: role)
        end
        long = board.call(w, :x)
        short = board.call(d - 2 * band, :y)
        add long, at: [x0, y0, z]
        add long, at: [x0, y0 + d - band, z]
        add short, at: [x0, y0 + band, z]
        add short, at: [x0 + w - band, y0 + band, z]
      end
    end

    # Boards on edge covering the beams and end joists, from the beam bottom
    # to the underside of the decking, tucked border_overhang in from the
    # decking's edge. Corners match the border (mitered unless butted).
    def add_fascia(beam_bottom)
      f = Lumber[fascia]
      ov = border_overhang
      joint = border == :butt ? :butt : :mitered
      frame_ring(joint, ov, ov, width - 2 * ov, depth - 2 * ov, f.thickness, frame_top - beam_bottom, beam_bottom,
                 fascia, "Fascia", :fascia, Tags::DECKING, edge_up: true)
    end

    # One ring per border row, outside in.
    def add_border
      return unless border?

      band = Lumber[decking].width
      border_rows.times do |k|
        inset = k * (band + decking_gap)
        frame_ring(border, inset, inset, width - 2 * inset, depth - 2 * inset, band, Lumber[decking].thickness,
                   frame_top, decking, "Border", :decking, Tags::DECKING)
      end
    end

    # Field boards: rows across the field rectangle at field_angle, each
    # board clipped to the rectangle. A row starts with a full board at the
    # front (front-left corner when angled); the last row is ripped to fit.
    # Every piece is a prism in its board's own axes, turned by field_angle,
    # so its grain and cut length follow the board.
    def add_field
      field_pieces.each do |piece|
        add Part.new(name: piece[:name], shape: :prism, profile: piece[:profile],
                     size: [piece[:length], piece[:width], Lumber[decking].thickness], material: decking_material,
                     tag: Tags::DECKING, stock: Lumber[decking], cut_length: piece[:length], role: :decking),
            at: [piece[:at][0], piece[:at][1], frame_top], rotate: field_angle
      end
    end

    public

    # The field boards, each { name:, profile: (board axes), at: [x, y] (where
    # the profile's origin sits), length: (long point), width: }.
    def field_pieces
      dk = Lumber[decking]
      a = field_angle * Math::PI / 180
      along = [Math.cos(a), Math.sin(a)]
      across = [-Math.sin(a), Math.cos(a)]
      lo = field_start
      rect = [[lo, lo], [width - lo, lo], [width - lo, depth - lo], [lo, depth - lo]]
      # The field rectangle in board axes: u along the boards, v across.
      uv = rect.map { |x, y| [x * along[0] + y * along[1], x * across[0] + y * across[1]] }
      v_end = uv.map(&:last).max
      v = uv.map(&:last).min
      pieces = []
      while v_end - v >= 0.25
        poly = clip(clip(uv, v, 1), v + dk.width, -1)
        if poly.size >= 3
          us = poly.map(&:first)
          vs = poly.map(&:last)
          u0 = us.min
          wide = vs.max - vs.min
          if wide >= 0.25
            pieces << { name: wide < dk.width - 1e-6 && !angled_field? ? "Field board (ripped)" : "Field board",
                        profile: poly.map { |pu, pv| [pu - u0, pv - v] },
                        at: [u0 * along[0] + v * across[0], u0 * along[1] + v * across[1]],
                        length: us.max - u0, width: wide }
          end
        end
        v += dk.width + decking_gap
      end
      pieces
    end

    private

    # Clip a convex polygon of [u, v] points to the side of the line v = at
    # where sign * (v - at) >= 0 (Sutherland-Hodgman, one edge).
    def clip(poly, at, sign)
      out = []
      poly.each_with_index do |p, i|
        q = poly[(i + 1) % poly.size]
        dp = sign * (p[1] - at)
        dq = sign * (q[1] - at)
        out << p if dp >= -1e-9
        if (dp >= -1e-9) != (dq >= -1e-9)
          t = dp / (dp - dq)
          out << [p[0] + t * (q[0] - p[0]), at]
        end
      end
      out.each_with_object([]) do |p, kept|
        kept << p unless kept.last && (kept.last[0] - p[0]).abs < 1e-6 && (kept.last[1] - p[1]).abs < 1e-6
      end.tap { |kept| kept.pop if kept.size > 1 && (kept.first[0] - kept.last[0]).abs < 1e-6 && (kept.first[1] - kept.last[1]).abs < 1e-6 }
    end

    # --- Checks ------------------------------------------------------------

    def add_checks
      joist_span_check(joist_length)

      check "Beam span" do
        warning "Piers are #{Units.ft_in(footing_spacing)} apart under #{beam_plies}-ply #{beam} beams, " \
                "with #{Units.ft_in(footing_inset)} overhang at each end; beam spans aren't checked yet (no beam table in rules/)"
      end

      check "One step up" do
        detail = "#{Units.inches(height)} above grade vs #{Units.inches(Rules::Steps::MAX_RISER)} max riser " \
                 "(#{Rules::Steps.citation}); above that the deck needs a step"
        height <= Rules::Steps::MAX_RISER ? passed(detail) : warning(detail)
      end

      check "Pier tops" do
        detail = "pier tops #{Units.inches(footing_top)} #{footing_top.negative? ? 'below' : 'above'} grade"
        footing_top >= 0 ? passed(detail) : failed("#{detail}: raise height or use shallower framing")
      end

      check "Ground contact" do
        if framing_clearance < Rules::GroundContact::WITHIN
          warning "framing is #{Units.inches(framing_clearance)} above grade: buy treated lumber rated for ground " \
                  "contact (UC4A) (#{Rules::GroundContact.citation}); a gravel bed under the deck helps it dry"
        else
          passed "framing is #{Units.inches(framing_clearance)} above grade"
        end
      end

      check "Field rows" do
        if angled_field?
          pieces = field_pieces
          shortest = pieces.map { |pc| pc[:length] }.min
          passed "#{pieces.size} field boards at #{field_angle}°; the shortest is #{Units.inches(shortest)} at its long point"
        else
          last = field_rows.last
          if last < 3.0
            warning "last field row is ripped to #{Units.inches(last)}: narrow rips split; consider adjusting the gap or depth"
          else
            passed "#{field_rows.size} rows; the last is #{Units.inches(last)} wide"
          end
        end
      end

      check "Decking span" do
        if field_angle.abs > Rules::DeckingSpan::MAX_ANGLE + 1e-9
          failed "field boards at #{field_angle}° cross the joists at less than 45° (#{Rules::DeckingSpan.citation}); " \
                 "boards running with the joists need the framing turned"
        else
          max = Rules::DeckingSpan.max_spacing(Lumber[decking].thickness, diagonal: angled_field?)
          detail = "joists #{Units.inches(joist_spacing)} o.c. vs #{Units.inches(max)} max for #{decking} decking " \
                   "#{angled_field? ? 'on the diagonal' : 'square to the joists'} (#{Rules::DeckingSpan.citation})"
          joist_spacing <= max + 1e-9 ? passed(detail) : failed(detail)
        end
      end
    end

    # Widths of the field rows, front to back (field boards along x).
    def field_rows
      field_pieces.map { |pc| pc[:width] }
    end
  end
end
