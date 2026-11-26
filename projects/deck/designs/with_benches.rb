# Shows one project using another: benches from projects/benches placed on the
# deck by anchor. Both benches share one definition, so editing the bench
# design updates both.

use :deck, :benches

design "14 × 12 deck with benches" do |d|
  deck = d.place Deck::Platform.new(width: 14.ft, depth: 12.ft, height: 30.inch)
  bench = Benches::Slatted.new(length: 6.ft)

  # Back to the house, centered, facing out.
  d.place bench, at: deck.anchor(:top_back_center).offset(y: -4.inch), align: :back_center

  # Back to the left edge, facing in.
  d.place bench, at: deck.anchor(:top_left_center).offset(x: 4.inch), align: :back_center, rotate: 90
end
