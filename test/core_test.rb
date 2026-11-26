require_relative "test_helper"

class UnitsTest < Minitest::Test
  include KvetchupTest

  def test_feet_and_inches
    assert_equal %(11'-9"), Units.ft_in(141)
    assert_equal %(1'-0"), Units.ft_in(12)
    assert_equal %(1'-0 1/2"), Units.ft_in(12.5)
    assert_equal %(3 1/2"), Units.ft_in(3.5)
    assert_equal %(0"), Units.ft_in(0)
    assert_equal %(3/16"), Units.inches(0.1875)
    assert_equal %(-2'-6"), Units.ft_in(-30)
  end

  def test_numeric_helpers_are_inches
    assert_equal 144.0, 12.ft
    assert_equal 16.0, 16.inch
  end
end

class GeometryTest < Minitest::Test
  include KvetchupTest

  def test_rotation_z_is_counterclockwise
    assert_point [0, 1, 0], Transform.rotation_z(90).apply([1, 0, 0])
  end

  def test_composition_applies_right_first
    t = Transform.translation([10, 0, 0]) * Transform.rotation_z(90)
    assert_point [10, 1, 0], t.apply([1, 0, 0])
  end

  def test_sketchup_array_is_column_major
    a = Transform.translation([1, 2, 3]).to_a
    assert_equal [1.0, 2.0, 3.0, 1.0], a[12, 4]
  end
end

class AssemblyTest < Minitest::Test
  include KvetchupTest

  class Box < Assembly
    params size: 10.inch

    def build
      add Kvetchup::Lumber.board("4x4", size, name: "Block", material: :cedar, tag: Kvetchup::Tags::FURNITURE, axis: :z)
      anchor :top, [0, 0, size]
    end
  end

  def test_unknown_params_are_rejected
    error = assert_raises(ArgumentError) { Box.new(sise: 3) }
    assert_match(/unknown param.*sise/, error.message)
  end

  def test_align_puts_the_anchor_at_the_target
    parent = Composition.new("test")
    placed = parent.place Box.new, at: [5, 5, 0], align: :top, rotate: 45
    assert_point [5, 5, 0], placed.anchor(:top)
  end

  def test_identical_assemblies_share_a_definition_key
    assert_equal Box.new.definition_key, Box.new(size: 10.0).definition_key
    refute_equal Box.new.definition_key, Box.new(size: 12).definition_key
  end

  def test_parts_count_every_placed_instance
    parent = Composition.new("test")
    box = Box.new
    3.times { |i| parent.place box, at: [i * 10, 0, 0] }
    assert_equal 3, parent.parts.size
  end
end
