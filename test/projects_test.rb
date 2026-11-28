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

class LowDeckTest < Minitest::Test
  include KvetchupTest

  def deck(**opts)
    Deck::LowPlatform.new(**opts)
  end

  def tops(d, role)
    d.each_part.select { |part, _| part.role == role }.map { |part, t| t.apply([0, 0, part.size[2]]).z }.uniq
  end

  def test_finished_size_and_height
    points = deck.each_part.reject { |part, _| part.shape == :cylinder || part.role == :hardware }
                 .flat_map { |part, t| part.corners.map { |c| t.apply(c) } }
    assert_in_delta 12.ft, points.map(&:x).max - points.map(&:x).min, 1e-6
    assert_in_delta 7.ft, points.map(&:y).max - points.map(&:y).min, 1e-6
    assert_in_delta 7.5, points.map(&:z).max, 1e-6
  end

  def test_piers_reach_past_the_deck_edge_by_their_overhang
    d = deck
    low, high = d.bounds
    reach = 5.0 - (d.frame_offset + 1.5) # pier radius past the deck's edge
    assert_in_delta 7.ft + 2 * reach, high.y - low.y, 1e-6
  end

  def test_beams_are_flush_with_the_joists
    d = deck
    assert_equal tops(d, :beam), tops(d, :joist)
    assert_in_delta 6.5, tops(d, :joist).first, 1e-6
  end

  def test_joists_hang_between_the_beams
    d = deck
    assert_in_delta 7.ft - 2 * d.frame_offset - 6.0, d.joist_length, 1e-6
  end

  def test_three_piers_per_beam_with_tops_at_grade
    d = deck
    assert_equal [12.0, 70.25, 128.5], d.footing_xs
    footings = d.parts.count { |p| p.shape == :cylinder }
    assert_equal 6, footings
    assert_in_delta 0.0, d.footing_top, 1e-6
  end

  def test_hardware_counts
    hw = Reports::CutList.new(deck).hardware.to_h
    assert_equal({ "ABA24-2Z" => 6, "LUC26Z" => 4, "LUS26-2Z" => 4, "LUS26Z" => 16 }, hw)
  end

  def test_beam_base_standoff_sets_the_gap_under_the_beam
    d = deck
    assert_in_delta 1.0, d.standoff, 1e-9
    base_tops = d.each_part.select { |p, _| p.name == "ABA24-2Z" }.map { |p, t| t.apply([0, 0, 0]).z }.uniq
    assert_equal [d.footing_top], base_tops
  end

  def parts_named(d, name)
    d.each_part.select { |part, _| part.name == name }
  end

  def test_border_and_fascia_are_four_mitered_boards_each
    d = deck
    assert_equal 4, parts_named(d, "Border (mitered)").size
    assert_equal 4, parts_named(d, "Fascia (mitered)").size
    lengths = parts_named(d, "Border (mitered)").map { |p, _| p.cut_length }.sort
    assert_equal [84.0, 84.0, 144.0, 144.0], lengths
  end

  def test_fascia_is_tucked_under_the_border
    d = deck
    outer = parts_named(d, "Fascia (mitered)").flat_map { |p, t| p.corners.map { |c| t.apply(c) } }
    assert_in_delta d.border_overhang, outer.map(&:y).min, 1e-6
    assert_in_delta d.frame_top, outer.map(&:z).max, 1e-6
  end

  def test_field_boards_run_between_the_end_borders
    d = deck
    lengths = parts_named(d, "Field board").map { |p, _| p.cut_length }.uniq
    assert_equal [12.ft - 2 * d.field_start], lengths
  end

  def test_doubled_joists_sit_under_the_end_seams
    d = deck
    doubled = d.joists.select { |_, plies| plies == 2 }.map(&:first)
    seam = d.border_width + d.decking_gap / 2 - d.frame_offset
    assert_in_delta seam, doubled.first + 1.5, 1e-6
    assert_in_delta d.frame_width - seam, doubled.last + 1.5, 1e-6
  end

  def test_one_step_check_warns_when_too_tall
    result = deck(height: 9.inch).check_results.find { |r| r.name == "One step up" }
    assert_equal :warn, result.status
  end

  def test_pier_check_fails_when_framing_is_too_deep
    result = deck(joist: "2x8", beam: "2x8").check_results.find { |r| r.name == "Pier tops" }
    assert_equal :fail, result.status
  end

  def test_beam_must_be_as_deep_as_the_joists
    assert_raises(ArgumentError) { deck(joist: "2x8", beam: "2x6", height: 10.inch) }
  end

  def test_unknown_border_is_rejected
    assert_raises(ArgumentError) { deck(border: :fancy) }
  end

  def test_butt_border_runs_the_front_and_back_full_length
    d = deck(border: :butt)
    borders = parts_named(d, "Border")
    assert_equal 4, borders.size
    assert_equal [84.0 - 2 * 5.5, 84.0 - 2 * 5.5, 144.0, 144.0], borders.map { |p, _| p.cut_length }.sort
    assert_equal 4, parts_named(d, "Fascia").size
    assert_empty parts_named(d, "Border (mitered)")
  end

  def test_butt_border_covers_the_same_outline
    points = parts_named(deck(border: :butt), "Border").flat_map { |p, t| p.corners.map { |c| t.apply(c) } }
    assert_in_delta 0.0, points.map(&:x).min, 1e-6
    assert_in_delta 12.ft, points.map(&:x).max, 1e-6
    assert_in_delta 7.ft, points.map(&:y).max, 1e-6
  end

  def test_double_butt_border_is_two_rings_with_a_doubled_joist_under_each_end_seam
    d = deck(border: :butt, border_rows: 2)
    assert_equal 8, parts_named(d, "Border").size
    w = 5.5
    g = d.decking_gap
    assert_in_delta 2 * w + g, d.border_width, 1e-9
    # The inner ring runs between the outer ring's front and back boards.
    assert_includes parts_named(d, "Border").map { |p, _| p.cut_length.round(4) }, (144.0 - 2 * (w + g)).round(4)
    doubled = d.joists.select { |_, plies| plies == 2 }.map { |x, _| x + 1.5 + d.frame_offset }
    expected = d.end_seams.flat_map { |s| [s, 12.ft - s] }.sort
    doubled.sort.zip(expected).each { |got, want| assert_in_delta want, got, 1e-6 }
    assert_equal [12.ft - 2 * d.field_start], parts_named(d, "Field board").map { |p, _| p.cut_length }.uniq
  end

  def test_zero_overhang_puts_the_border_flush_with_the_fascia
    d = deck(border: :butt, border_rows: 2, border_overhang: 0)
    fascia = parts_named(d, "Fascia").flat_map { |p, t| p.corners.map { |c| t.apply(c) } }
    assert_in_delta 0.0, fascia.map(&:y).min, 1e-6
    assert_in_delta 12.ft, fascia.map(&:x).max, 1e-6
  end

  def test_no_border_runs_the_field_to_the_edge_without_doubled_joists
    d = deck(border: :none)
    assert_empty parts_named(d, "Border (mitered)")
    assert_equal [12.ft], parts_named(d, "Field board").map { |p, _| p.cut_length }.uniq
    assert d.joists.all? { |_, plies| plies == 1 }
  end

  def field_area(d)
    (parts_named(d, "Field board") + parts_named(d, "Field board (ripped)")).sum { |p, _| p.volume / p.size[2] }
  end

  def test_diagonal_field_stays_inside_the_border_and_covers_it
    d = deck(field_angle: 45, joist_spacing: 12.inch)
    points = parts_named(d, "Field board").flat_map { |p, t| p.corners.map { |c| t.apply(c) } }
    lo = d.field_start
    assert_operator points.map(&:x).min, :>=, lo - 1e-6
    assert_operator points.map(&:x).max, :<=, 12.ft - lo + 1e-6
    assert_operator points.map(&:y).min, :>=, lo - 1e-6
    assert_operator points.map(&:y).max, :<=, 7.ft - lo + 1e-6
    # Same coverage as square boards, give or take the gaps.
    assert_in_delta field_area(deck), field_area(d), 0.03 * field_area(deck)
  end

  def test_diagonal_field_gets_seam_blocking
    assert_empty parts_named(deck, "Seam blocking")
    d = deck(field_angle: 45, joist_spacing: 12.inch)
    blocks = parts_named(d, "Seam blocking")
    assert_equal 2 * (d.joists.size - 1), blocks.size
  end

  def decking_span(**opts)
    deck(**opts).check_results.find { |r| r.name == "Decking span" }.status
  end

  def test_decking_span_check
    assert_equal :ok, decking_span
    assert_equal :fail, decking_span(field_angle: 45)
    assert_equal :ok, decking_span(field_angle: 45, joist_spacing: 12.inch)
    assert_equal :fail, decking_span(field_angle: 60, joist_spacing: 12.inch)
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
