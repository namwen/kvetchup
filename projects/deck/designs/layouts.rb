# Decking layouts side by side, to compare. Each row is a border style, each
# column a field-board direction; every deck gets its own "Render <name>"
# scene looking at it from the front-left, plus the usual Plan and Framing
# Plan of the whole grid.
#
# To try a layout on the real deck, copy its options into low_7x12.rb.

use :deck

base = { width: 12.ft, depth: 8.ft } # keep in step with low_7x12.rb

borders = [
  ["Mitered frame", { border: :mitered }],
  ["Butt frame", { border: :butt }],
  ["Double butt frame", { border: :butt, border_rows: 2 }],
  ["Double butt frame, flush", { border: :butt, border_rows: 2, border_overhang: 0 }],
  ["No frame", { border: :none }],
]
fields = [
  ["long", { field_angle: 0 }],
  # Diagonal boards need joists closer together (Rules::DeckingSpan).
  ["diagonal", { field_angle: 45, joist_spacing: 12.inch }],
]

gap = 4.ft
layouts = borders.each_with_index.flat_map do |(border_name, border_opts), row|
  fields.each_with_index.map do |(field_name, field_opts), col|
    { name: "#{border_name}, #{field_name}", options: base.merge(border_opts).merge(field_opts),
      at: [col * (base[:width] + gap), row * (base[:depth] + gap), 0] }
  end
end

views = layouts.map do |layout|
  x, y, = layout[:at]
  cx = x + base[:width] / 2
  cy = y + base[:depth] / 2
  { name: layout[:name], eye: [cx - 5.ft, cy - 11.ft, 7.ft], target: [cx, cy, 0] }
end

design "Decking layouts", iso_from: [-1, -1.4, 1.2], views: views do |d|
  layouts.each do |layout|
    d.place Deck::LowPlatform.new(title: layout[:name], **layout[:options]), at: layout[:at]
  end
end
