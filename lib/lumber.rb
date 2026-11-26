module Kvetchup
  Stock = Struct.new(:name, :thickness, :width, :category)

  module Lumber
    # Nominal name => actual dressed size, in inches.
    STOCK = [
      Stock.new("2x4", 1.5, 3.5, :dimensional),
      Stock.new("2x6", 1.5, 5.5, :dimensional),
      Stock.new("2x8", 1.5, 7.25, :dimensional),
      Stock.new("2x10", 1.5, 9.25, :dimensional),
      Stock.new("2x12", 1.5, 11.25, :dimensional),
      Stock.new("4x4", 3.5, 3.5, :timber),
      Stock.new("4x6", 3.5, 5.5, :timber),
      Stock.new("6x6", 5.5, 5.5, :timber),
      Stock.new("5/4x6", 1.0, 5.5, :decking),
      Stock.new("1x4", 0.75, 3.5, :board),
      Stock.new("1x6", 0.75, 5.5, :board),
    ].map { |s| [s.name, s] }.to_h.freeze

    # Lengths a typical yard stocks, in inches. Used to suggest what to buy.
    STOCK_LENGTHS = [8, 10, 12, 14, 16, 20].map { |f| f * 12.0 }.freeze

    def self.[](name)
      return name if name.is_a?(Stock)

      STOCK.fetch(name.to_s) { raise KeyError, "Unknown lumber #{name.inspect}; known: #{STOCK.keys.join(', ')}" }
    end

    # A board whose length runs along `axis`, with its min corner at the local
    # origin. edge_up: true stands it on edge (joists); false lays it flat (decking).
    # Posts use axis: :z. rip: narrows the board's width (a ripped last deck board).
    def self.board(stock, length, name:, material:, tag:, axis: :x, edge_up: true, rip: nil, role: nil, existing: false)
      s = self[stock]
      t = s.thickness
      w = rip || s.width
      size =
        case axis
        when :x then edge_up ? [length, t, w] : [length, w, t]
        when :y then edge_up ? [t, length, w] : [w, length, t]
        when :z then [t, w, length]
        else raise ArgumentError, "axis must be :x, :y or :z"
        end
      Part.new(name: name, size: size, material: material, tag: tag, stock: s, cut_length: length, role: role,
               existing: existing)
    end
  end
end
