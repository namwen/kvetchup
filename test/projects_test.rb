require_relative "test_helper"

Kvetchup.use :deck, :benches

class DeckTest < Minitest::Test
  include KvetchupTest

  def test_joists_on_16_inch_centers_with_both_end_joists
    deck = Deck::Platform.new(width: 14.ft)
    xs = deck.joist_xs
    assert_equal 0.0, xs.first
    assert_equal 14.ft - 1.5, xs.last
    assert_equal 16.0 - 0.75, xs[1]
    assert_equal 12, xs.size
  end

  def test_joist_span_check_passes_within_table
    result = Deck::Platform.new(depth: 10.ft).check_results.find { |r| r.name == "Joist span" }
    assert_equal :ok, result.status
  end

  def test_joist_span_check_fails_beyond_table
    result = Deck::Platform.new(depth: 14.ft, joist: "2x6").check_results.find { |r| r.name == "Joist span" }
    assert_equal :fail, result.status
  end

  def test_too_low_for_a_drop_beam
    assert_raises(ArgumentError) { Deck::Platform.new(height: 12.inch) }
  end

  def test_decking_covers_the_depth
    deck = Deck::Platform.new(depth: 10.ft)
    decking = deck.each_part.select { |part, _| part.role == :decking }
    far_edge = decking.map { |part, t| t.apply([0, part.size[1], 0]).y }.max
    assert_in_delta 10.ft, far_edge, 1e-6
  end
end

class BenchTest < Minitest::Test
  include KvetchupTest

  def test_cut_list
    cuts = Reports::CutList.new(Benches::Slatted.new(length: 6.ft)).cuts
    by_name = cuts.map { |c| [c.names.first, [c.qty, c.length]] }.to_h
    assert_equal [3, 72.0], by_name["Seat slat"]
    assert_equal [4, 16.5], by_name["Leg"]
    assert_equal [2, 61.0], by_name["Long apron"]
    assert_equal [2, 8.5], by_name["End apron"]
  end

  def test_back_center_anchor_is_on_the_floor_at_the_back
    bench = Benches::Slatted.new
    assert_point [36, bench.depth, 0], bench.anchor(:back_center)
  end
end

class CutListTest < Minitest::Test
  include KvetchupTest

  def test_purchase_prefers_less_total_length
    parent = Composition.new("test")
    [61, 61, 61, 61, 8.5, 8.5, 8.5, 8.5].each_with_index do |len, i|
      parent.place Lumber.board("2x4", len, name: "Piece", material: :cedar, tag: Tags::FURNITURE), at: [0, i * 4, 0]
    end
    boards = Reports::CutList.new(parent).purchase.values.first[:boards]
    assert_equal({ 12.ft => 2 }, boards)
  end

  def test_oversize_cuts_are_flagged
    parent = Composition.new("test")
    parent.place Lumber.board("2x8", 22.ft, name: "Long", material: :cedar, tag: Tags::FRAMING)
    assert_equal [22.ft], Reports::CutList.new(parent).purchase.values.first[:oversize]
  end
end

class DesignsTest < Minitest::Test
  include KvetchupTest

  Kvetchup.design_paths.each do |path|
    design = Kvetchup.load_design(path)
    define_method("test_#{design.id.tr('/', '_')}_builds") do
      root = Kvetchup.load_design(path).root
      refute_empty root.parts, "#{design.id} has no parts"
      root.check_results # checks must run without raising
    end
  end

  def test_shared_bench_appears_twice_in_the_deck_design
    root = Kvetchup.load_design("deck/with_benches").root
    slats = root.parts.count { |p| p.name == "Seat slat" }
    assert_equal 6, slats
  end
end
