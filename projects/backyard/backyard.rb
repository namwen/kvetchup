# The existing site: house, fence, gate and yard. Other designs place their
# projects onto Backyard::Site, so everything shares one set of coordinates.
#
# Site coordinates (inches, like everything else):
#   origin  the yard's northwest corner, where the house line meets the west fence
#   +x      south, along the west fence
#   +y      east, along the house
#   z = 0   yard grade (roughly flat; a marginal slope east to west isn't modeled)
#
# Each number is tagged with where it came from:
#   MEASURED  taped on site
#   PLAN      scaled off the floor plan, roughly ±6"
#   SKETCH    proportioned off the hand sketch (not to scale), rough
#   ASSUMED   a guess; replace it when measured

module Backyard
  NORTH = [-1, 0].freeze

  # For sun angles. Private, so it lives in .env (see .env.example), not here.
  # nil when .env doesn't set it; SketchUp then uses its default location.
  LOCATION = Env.site_location

  # Wall heights, grade to top of gutter. No roofs are modeled.
  GARAGE_HEIGHT = 99.inch       # MEASURED
  MAIN_HEIGHT = 129.inch        # MEASURED at the primary bedroom; ASSUMED for the rest of the house
  WING_HEIGHT = 18.ft           # ASSUMED, two stories
  FENCE_HEIGHT = 6.ft           # MEASURED; ASSUMED to be to the top of the 2x4 cap
  LATTICE_HEIGHT = 1.ft         # MEASURED, lattice topper incl. its 2x4 cap (cap ASSUMED from photo)

  # Along the house line (x = 0), from the west fence going east:
  GATE = 4.ft                   # MEASURED (approx.), garage corner to west fence
  HOUSE_WALL = 19.ft            # MEASURED as 23' together with the gate
  WING_LENGTH = 18.ft + 6.inch  # MEASURED
  SIDE_FENCE = 4.ft + 6.inch    # MEASURED, fence east of the wing
  WING_DEPTH = 14.ft            # MEASURED, how far the wing sticks into the yard

  WING_WEST = GATE + HOUSE_WALL                 # y of the wing's west face
  WING_EAST = WING_WEST + WING_LENGTH           # y of the wing's east face
  EAST_FENCE_Y = WING_EAST + SIDE_FENCE         # 46'-0"

  WEST_FENCE = 31.ft + 10.inch  # MEASURED
  EAST_FENCE = 27.ft            # MEASURED (14' along the wing + 13')
  # The south fence measured 46'-6"; the points below make it 46'-3". The 3"
  # is within taping error, so the house-line measurements win.

  FENCE_POINTS = [
    [0, GATE],                        # garage corner
    [0, 0],                           # gate to the west fence
    [WEST_FENCE, 0],                  # west fence
    [EAST_FENCE, EAST_FENCE_Y],       # south fence
    [0, EAST_FENCE_Y],                # east fence
    [0, WING_EAST],                   # short fence back to the wing
  ].freeze
  GATE_RUNS = [0].freeze
  LATTICE_RUNS = [2].freeze           # MEASURED: lattice topper on the south fence only

  YARD_OUTLINE = [
    [0, 0], [WEST_FENCE, 0], [EAST_FENCE, EAST_FENCE_Y], [0, EAST_FENCE_Y],
    [0, WING_EAST], [WING_DEPTH, WING_EAST], [WING_DEPTH, WING_WEST], [0, WING_WEST],
  ].freeze

  # One-story body of the house, west of the house line, in two parts: the
  # garage (lower) and the rest. PLAN, except the house-line edge, which is
  # MEASURED.
  GARAGE_EAST = 14.ft + 2.inch  # PLAN, y of the garage's east wall
  GARAGE_OUTLINE = [
    [0, GATE], [0, GARAGE_EAST], [-21.ft - 6.inch, GARAGE_EAST], [-21.ft - 6.inch, GATE],
  ].freeze
  MAIN_OUTLINE = [
    [0, GARAGE_EAST], [0, WING_EAST], [-38.ft - 6.inch, WING_EAST], [-38.ft - 6.inch, WING_WEST],
    [-25.ft - 10.inch, WING_WEST], [-25.ft - 10.inch, GARAGE_EAST],
  ].freeze

  # The patio fills the notch between the gate and the wing, out from the
  # house line. Its surface is the z = 0 reference: the yard door threshold
  # was measured 2" above it.
  PATIO_WEST = 6.inch                       # MEASURED, off the west fence
  PATIO_EAST = WING_WEST - 18.inch          # MEASURED, 18" off the wing
  PATIO_DEPTH = 13.ft                       # MEASURED along its east edge
  PATIO_THICKNESS = 2.375.inch              # ASSUMED, 60 mm concrete pavers (base not drawn)
  # The southwest corner is cut out in a curve around a tree. Its west edge
  # measured 9' and its south edge 18'-9", so the cutout reaches 4' up the
  # west edge and 2'-3" along the south edge. MEASURED ends; the curve between
  # them is drawn as a quarter ellipse (SKETCH).
  PATIO_CUT_ALONG_WEST = PATIO_DEPTH - 9.ft                               # 4'-0"
  PATIO_CUT_ALONG_SOUTH = (PATIO_EAST - PATIO_WEST) - (18.ft + 9.inch)    # 2'-3"
  PATIO_CUT_SEGMENTS = 12

  def self.patio_outline
    corner = [PATIO_DEPTH, PATIO_WEST]
    arc = (0..PATIO_CUT_SEGMENTS).map do |i|
      t = (PATIO_CUT_SEGMENTS - i) * (Math::PI / 2) / PATIO_CUT_SEGMENTS
      [corner[0] - PATIO_CUT_ALONG_WEST * Math.cos(t), corner[1] + PATIO_CUT_ALONG_SOUTH * Math.sin(t)]
    end
    [[0, PATIO_WEST], [0, PATIO_EAST], [PATIO_DEPTH, PATIO_EAST]] + arc
  end
  PATIO_OUTLINE = patio_outline.freeze

  # The tree in the patio cutout. Canopy radius MEASURED as 8-10' (so 16-20'
  # across; 13' used). Canopy bottom ~8', clear of the fence (estimated on
  # site). Trunk position, trunk size and canopy depth are ASSUMED.
  TREE = {
    at: [PATIO_DEPTH - 1.ft - 6.inch, PATIO_WEST + 9.inch],
    trunk: 8.inch, canopy: 13.ft, canopy_bottom: 8.ft, canopy_depth: 6.ft,
  }.freeze
  # Realistic stand-in for the Render scenes (see assets/README.md). Scaled
  # evenly to the overall height above, keeping the model's own shape.
  TREE_MODEL = { file: "magnolia-trees.skp", object: "Group#117" }.freeze

  # Eye-level Render scenes; designs built on the site can pass these on.
  EYE = 64.inch
  VIEWS = [
    { name: "Patio from Yard Door", eye: [1.ft, 3.ft, EYE], target: [30.ft, 22.ft, 0] },
    { name: "House from Back Fence", eye: [28.ft, 17.ft, EYE], target: [0, 12.ft, 5.ft] },
  ].freeze

  # Minimum distance from any fence to new structures (the owner's figure
  # for the legal setback; confirm with the city before building).
  SETBACK = 3.ft

  # Shortest distance from a point [x, y] to the fence line, in inches.
  def self.distance_to_fence(point)
    px, py = point
    FENCE_POINTS.each_cons(2).map do |(ax, ay), (bx, by)|
      dx = bx - ax
      dy = by - ay
      t = (((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy).to_f).clamp(0.0, 1.0)
      Math.hypot(px - (ax + t * dx), py - (ay + t * dy))
    end.min
  end

  # The largest x (furthest south) an edge running east-west from y_from to
  # y_to can sit at and stay setback from the slanted south fence.
  def self.south_edge_for_setback(y_from, y_to, setback = SETBACK)
    (ax, ay), (bx, by) = FENCE_POINTS[2], FENCE_POINTS[3]
    cos = (by - ay).abs / Math.hypot(bx - ax, by - ay)
    [y_from, y_to].map { |y| ax + (bx - ax) * (y - ay) / (by - ay) - setback / cos }.min
  end

  # The lawn sits a touch below the patio so their surfaces don't overlap in
  # the model. ASSUMED; nobody has measured it.
  LAWN_DROP = 0.5.inch

  # Windows and doors on the yard-facing walls. Positions along the walls are
  # PLAN (the sketch confirms the door is the garage opening nearer the gate).
  # Sills are MEASURED from grade to the bottom of the sill, except the
  # upstairs ones; heads and upstairs sills are SKETCH or ASSUMED.
  # face: which way the wall faces; plane: where that wall is; from/to: the
  # opening's extent along the wall.
  WING_SILL = 71.inch             # MEASURED, every first-floor wing window
  WING_HEAD = 8.ft                # ASSUMED
  OPENINGS = [
    { name: "Primary bedroom window", face: :south, plane: 0, from: 17.ft, to: 22.ft + 5.inch, sill: 54.inch, head: 103.inch },
    { name: "Garage window", face: :south, plane: 0, from: 9.ft + 10.inch, to: 13.ft + 5.inch, sill: 45.inch, head: 73.inch },
    { name: "Yard door", face: :south, plane: 0, from: 4.ft + 8.inch, to: 7.ft + 10.inch, sill: 2.inch, head: 6.ft + 10.inch, door: true },
    { name: "Wing bedroom window", face: :south, plane: WING_DEPTH, from: 27.ft + 4.inch, to: 33.ft + 9.inch, sill: WING_SILL, head: WING_HEAD },
    { name: "Upstairs bedroom window", face: :south, plane: WING_DEPTH, from: 25.ft + 2.inch, to: 32.ft + 1.inch, sill: 12.ft, head: 16.ft },
    { name: "Wing bath window", face: :west, plane: WING_WEST, from: 2.ft + 10.inch, to: 5.ft + 1.inch, sill: WING_SILL, head: WING_HEAD },
    { name: "Wing bedroom west window", face: :west, plane: WING_WEST, from: 6.ft + 6.inch, to: 13.ft + 1.inch, sill: WING_SILL, head: WING_HEAD },
    { name: "Upstairs west window", face: :west, plane: WING_WEST, from: 4.ft + 1.inch, to: 10.ft + 2.inch, sill: 12.ft, head: 16.ft },
    { name: "Stair window", face: :east, plane: WING_EAST, from: 6.inch, to: 3.ft + 3.inch, sill: WING_SILL, head: WING_HEAD },
    { name: "Upstairs hall window", face: :east, plane: WING_EAST, from: 11.ft + 8.inch, to: 13.ft + 6.inch, sill: 12.ft, head: 16.ft },
  ].freeze

  # Rough massing of the house: walls only, no roof. Windows and doors are
  # panels set on the wall faces.
  class House < Assembly
    params garage_height: GARAGE_HEIGHT, main_height: MAIN_HEIGHT, wing_height: WING_HEIGHT

    def build
      add Parts.prism(name: "Garage", points: GARAGE_OUTLINE, height: garage_height, material: :house, tag: Tags::HOUSE, existing: true)
      add Parts.prism(name: "House", points: MAIN_OUTLINE, height: main_height, material: :house, tag: Tags::HOUSE, existing: true)
      add Parts.block(name: "Bedroom wing", size: [WING_DEPTH, WING_LENGTH, wing_height],
                      material: :house, tag: Tags::HOUSE, existing: true),
          at: [0, WING_WEST, 0]
      OPENINGS.each { |o| add_opening(o) }

      door = OPENINGS.find { |o| o[:door] }
      anchor :yard_door_threshold, [0, (door[:from] + door[:to]) / 2, door[:sill]]
    end

    private

    PANEL = 1.inch

    def add_opening(o)
      width = o[:to] - o[:from]
      height = o[:head] - o[:sill]
      size, at =
        case o[:face]
        when :south then [[PANEL, width, height], [o[:plane], o[:from], o[:sill]]]
        when :west then [[width, PANEL, height], [o[:from], o[:plane] - PANEL, o[:sill]]]
        when :east then [[width, PANEL, height], [o[:from], o[:plane], o[:sill]]]
        else raise ArgumentError, "#{o[:name]}: unknown face #{o[:face].inspect}"
        end
      add Parts.block(name: o[:door] ? "Door" : "Window", size: size, material: o[:door] ? :door : :glass,
                      tag: Tags::HOUSE, existing: true),
          at: at
    end
  end

  # One straight run of fence (or a gate) along local x, centered on y = 0.
  # The yard is on its +y side (FENCE_POINTS run counterclockwise around the
  # yard). It has a post at its start; the next run, or Fence, supplies the
  # end post.
  #
  # From the ground up: a 1x6 kickboard on the yard face, vertical boards,
  # and a 2x4 cap laid flat. With a lattice topper, the lattice sits on that
  # cap between the posts, the posts run up through it, and a second flat 2x4
  # caps the lot.
  class FenceRun < Assembly
    params length: 8.ft, height: FENCE_HEIGHT, post: "4x4", max_post_spacing: 8.ft, gate: false,
           board_thickness: 0.75.inch, ground_gap: 2.inch, cap: "2x4", kickboard: "1x6",
           lattice: 0, start_post_top: nil

    # Height of the posts' tops: just under the top cap.
    def self.post_top(height:, lattice:, cap: "2x4")
      height + lattice - Lumber[cap].thickness
    end

    def label
      "#{gate ? 'Gate' : 'Fence run'} #{Units.ft_in(length)}"
    end

    def build
      pst = Lumber[post]
      half = pst.thickness / 2
      cap_stock = Lumber[cap]
      kick = Lumber[kickboard]
      rail = height - cap_stock.thickness           # top of the boards
      top = self.class.post_top(height: height, lattice: lattice, cap: cap)
      spans = gate ? 1 : [(length.to_f / max_post_spacing.to_f).ceil, 1].max

      spans.times do |i|
        x = i * length / spans
        bay = (i + 1) * length / spans - x - pst.thickness
        post_height = i.zero? && start_post_top ? [start_post_top, top].max : top
        add Lumber.board(pst, post_height, axis: :z, name: "Fence post", material: :redwood, tag: Tags::FENCE, existing: true),
            at: [x - half, -half, 0]
        add Parts.block(name: gate ? "Gate" : "Fence boards", size: [bay, board_thickness, rail - ground_gap],
                        material: :fence, tag: Tags::FENCE, existing: true),
            at: [x + half, -board_thickness / 2, ground_gap]
        add Lumber.board(kick, bay, name: "Kickboard", material: :redwood, tag: Tags::FENCE, existing: true),
            at: [x + half, board_thickness / 2, 0]
        next unless lattice.positive?

        add Lumber.board(cap_stock, bay, edge_up: false, name: "Fence rail", material: :redwood, tag: Tags::FENCE, existing: true),
            at: [x + half, -cap_stock.width / 2, rail]
        add Parts.sheet(name: "Lattice", width: bay, height: top - height, material: :lattice, tag: Tags::FENCE,
                        existing: true),
            at: [x + half, 0, height]
      end
      # The top cap runs the full length and over the posts at each end.
      add Lumber.board(cap_stock, length + pst.thickness, edge_up: false, name: "Fence cap", material: :redwood,
                                                         tag: Tags::FENCE, existing: true),
          at: [-half, -cap_stock.width / 2, top]
      anchor :start, [0, 0, 0]
      anchor :end, [length, 0, 0]
    end
  end

  # A fence along a path of [x, y] points; gates lists which runs are gates
  # and lattice_runs which carry the lattice topper.
  class Fence < Assembly
    params points: [], gates: [], lattice_runs: [], lattice: LATTICE_HEIGHT, height: FENCE_HEIGHT, post: "4x4"

    def build
      previous_top = nil
      points.each_cons(2).with_index do |(a, b), i|
        dx = b[0] - a[0]
        dy = b[1] - a[1]
        topper = lattice_runs.include?(i) ? lattice : 0
        run = FenceRun.new(length: Math.hypot(dx, dy), height: height, post: post, gate: gates.include?(i),
                           lattice: topper, start_post_top: previous_top)
        add run, at: [a[0], a[1], 0], rotate: Math.atan2(dy, dx) * 180 / Math::PI
        previous_top = FenceRun.post_top(height: height, lattice: topper)
      end
      pst = Lumber[post]
      last = points.last
      add Lumber.board(pst, previous_top, axis: :z, name: "Fence post", material: :redwood, tag: Tags::FENCE, existing: true),
          at: [last[0] - pst.thickness / 2, last[1] - pst.width / 2, 0]
    end
  end

  # Everything already there. New projects get placed relative to its anchors.
  class Site < Assembly
    def label
      "Existing site"
    end

    def build
      house = add House.new
      add Fence.new(points: FENCE_POINTS, gates: GATE_RUNS, lattice_runs: LATTICE_RUNS)
      add Parts.prism(name: "Yard", points: YARD_OUTLINE, height: 1.inch, material: :grass, tag: Tags::GROUND, existing: true),
          at: [0, 0, -1.inch - LAWN_DROP]
      add Parts.prism(name: "Patio", points: PATIO_OUTLINE, height: PATIO_THICKNESS, material: :pavers,
                      tag: Tags::PATIO, existing: true),
          at: [0, 0, -PATIO_THICKNESS]
      add_tree

      anchor :yard_door_threshold, house.anchor(:yard_door_threshold)
      anchor :patio_nw, [0, PATIO_WEST, 0]
      anchor :patio_ne, [0, PATIO_EAST, 0]
      anchor :patio_se, [PATIO_DEPTH, PATIO_EAST, 0]
      anchor :yard_nw, [0, 0, 0]
      anchor :yard_sw, [WEST_FENCE, 0, 0]
      anchor :yard_se, [EAST_FENCE, EAST_FENCE_Y, 0]
      anchor :yard_ne, [0, EAST_FENCE_Y, 0]
      anchor :wing_south_face_center, [WING_DEPTH, (WING_WEST + WING_EAST) / 2, 0]
      anchor :wing_west_face_center, [WING_DEPTH / 2, WING_WEST, 0]
    end

    private

    # Trunk plus a flat-bottomed canopy: enough for shade and clearances.
    def add_tree
      x, y = TREE[:at]
      add Part.new(name: "Tree trunk", shape: :cylinder, size: [TREE[:trunk], TREE[:trunk], TREE[:canopy_bottom]],
                   material: :bark, tag: Tags::TREES, existing: true),
          at: [x, y, 0]
      add Part.new(name: "Tree canopy", shape: :cylinder, size: [TREE[:canopy], TREE[:canopy], TREE[:canopy_depth]],
                   material: :foliage, tag: Tags::TREES, existing: true),
          at: [x, y, TREE[:canopy_bottom]]
      return unless Parts.model_available?(TREE_MODEL[:file])

      add Parts.model(name: "Tree", file: TREE_MODEL[:file], object: TREE_MODEL[:object],
                      size: [TREE[:canopy], TREE[:canopy], TREE[:canopy_bottom] + TREE[:canopy_depth]],
                      fit: :height, tag: Tags::TREES_RENDER, existing: true),
          at: [x, y, 0]
    end
  end
end
