require_relative "test_helper"

Kvetchup.use :backyard

class BackyardTest < Minitest::Test
  include KvetchupTest

  def site
    @site ||= Backyard::Site.new
  end

  def test_house_line_adds_up_to_the_east_fence
    assert_equal 46.ft, Backyard::EAST_FENCE_Y
  end

  def test_south_fence_is_within_three_inches_of_the_measured_length
    a, b = Backyard::FENCE_POINTS[2], Backyard::FENCE_POINTS[3]
    length = Math.hypot(b[0] - a[0], b[1] - a[1])
    assert_in_delta 46.ft + 6.inch, length, 3.5
  end

  def test_existing_things_stay_out_of_the_cut_list
    assert_empty Reports::CutList.new(site).cuts
    assert_empty Reports::CutList.new(site).other_items
  end

  def test_fence_has_one_gate
    assert_equal 1, site.parts.count { |p| p.name == "Gate" }
  end

  def test_yard_door_threshold_is_two_inches_up
    assert_in_delta 2.0, site.anchor(:yard_door_threshold).z, 1e-9
  end

  def test_patio_edges_match_the_tape
    outline = Backyard::PATIO_OUTLINE
    west_edge = outline.last[0] - outline.first[0]
    south_edge = outline[2][1] - outline[3][1]
    assert_in_delta 9.ft, west_edge, 1e-9
    assert_in_delta 18.ft + 9.inch, south_edge, 1e-9
    assert_in_delta 21.ft, Backyard::PATIO_EAST - Backyard::PATIO_WEST, 1e-9
  end

  def test_patio_stops_short_of_the_wing
    assert_operator site.anchor(:patio_se).y, :<, Backyard::WING_WEST
    assert_operator Backyard::PATIO_DEPTH, :<, Backyard::WING_DEPTH
  end

  def test_garage_is_lower_than_the_rest_of_the_house
    garage = site.parts.find { |p| p.name == "Garage" }
    house = site.parts.find { |p| p.name == "House" }
    assert_in_delta 99.inch, garage.size[2], 1e-9
    assert_in_delta 129.inch, house.size[2], 1e-9
  end

  def test_tree_canopy_clears_the_fence
    assert_operator Backyard::TREE[:canopy_bottom], :>, Backyard::FENCE_HEIGHT
  end

  def test_existing_site_design_takes_its_location_from_env
    design = Kvetchup.load_design("backyard/existing")
    assert_equal Env.site_location, design.location
    assert_equal Backyard::NORTH, design.north
  end

  def test_env_parsing
    values = Env.parse(<<~TEXT)
      # comment
      KVETCHUP_SITE_CITY="Somewhere, ST"
      KVETCHUP_SITE_LATITUDE = 40.5

      NOT_A_SETTING
    TEXT
    assert_equal({ "KVETCHUP_SITE_CITY" => "Somewhere, ST", "KVETCHUP_SITE_LATITUDE" => "40.5" }, values)
  end

  def test_prism_volume_uses_the_outline_area
    slab = Parts.prism(name: "L", points: [[0, 0], [2, 0], [2, 1], [1, 1], [1, 2], [0, 2]], height: 3,
                       material: :concrete, tag: Tags::GROUND)
    assert_in_delta 9.0, slab.volume, 1e-9
  end
end
