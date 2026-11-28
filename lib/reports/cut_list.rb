require "fileutils"

module Kvetchup
  module Reports
    # Groups every lumber part into a cut list, then suggests what to buy by
    # packing cuts into stock lengths (first-fit decreasing). It's a starting
    # point for an order, not an optimizer.
    class CutList
      Cut = Struct.new(:stock, :material, :length, :qty, :names)
      Board = Struct.new(:length, :cuts)

      CONCRETE_CU_FT_PER_80LB_BAG = 0.6

      attr_reader :title, :kerf

      def initialize(assembly, kerf: 0.125, stock_lengths: Lumber::STOCK_LENGTHS)
        @title = assembly.label
        @parts = assembly.parts.reject(&:existing?)
        @kerf = kerf
        @stock_lengths = stock_lengths.sort
      end

      def cuts
        @parts.select(&:lumber?)
              .group_by { |p| [p.stock.name, p.material, (p.cut_length * 16).round] }
              .map { |(_, material, _), ps| Cut.new(ps.first.stock, material, ps.first.cut_length, ps.size, ps.map(&:name).uniq) }
              .sort_by { |c| [c.stock.name, c.material.to_s, -c.length] }
      end

      # { [stock name, material] => { boards: { length => count }, oversize: [lengths] } }
      def purchase
        cuts.group_by { |c| [c.stock.name, c.material] }.map do |key, group|
          [key, pack(group.flat_map { |c| [c.length] * c.qty })]
        end.to_h
      end

      # Non-lumber parts: [name, material, qty, volume of one in cubic inches]
      # Connectors, by model: [model, qty].
      def hardware
        @parts.select { |p| p.role == :hardware }.group_by(&:name).map { |name, ps| [name, ps.size] }.sort
      end

      def other_items
        @parts.reject { |p| p.lumber? || p.role == :hardware }.group_by(&:name).map do |name, ps|
          [name, ps.first.material, ps.size, ps.first.volume]
        end
      end

      def concrete_cu_ft
        other_items.select { |_, material, _, _| material == :concrete }.sum { |_, _, qty, vol| qty * vol } / 1728.0
      end

      def to_text
        out = ["CUT LIST — #{title}", ""]
        cuts.group_by { |c| [c.stock.name, c.material] }.each do |(stock, material), group|
          out << "  #{stock}  #{Materials.label(material)}"
          group.each { |c| out << format("    %3d × %-12s %s", c.qty, Units.ft_in(c.length), c.names.join(", ")) }
          out << ""
        end

        out << "SUGGESTED PURCHASE (#{Units.inches(kerf)} kerf per cut; check what your yard stocks)"
        purchase.each do |(stock, material), info|
          boards = info[:boards].map { |len, n| "#{n} × #{Units.ft_in(len)}" }.join(", ")
          out << "  #{stock} #{Materials.label(material)}: #{boards.empty? ? '—' : boards}"
          info[:oversize].each do |len|
            out << "    ! #{Units.ft_in(len)} is longer than any stock length: splice or special order"
          end
        end

        unless hardware.empty?
          out << "" << "HARDWARE"
          hardware.each do |model, qty|
            info = Hardware[model]
            out << format("  %3d × %-10s %s", qty, model, info[:description])
            out << "                 fasteners: #{info[:fasteners]}"
          end
        end

        unless other_items.empty?
          out << "" << "OTHER"
          other_items.each { |name, _, qty, _| out << format("  %3d × %s", qty, name) }
          if concrete_cu_ft.positive?
            bags = (concrete_cu_ft / CONCRETE_CU_FT_PER_80LB_BAG).ceil
            out << format("  Concrete ≈ %.1f cu ft (about %d × 80 lb bags)", concrete_cu_ft, bags)
          end
        end
        out.join("\n") + "\n"
      end

      def to_csv
        rows = [%w[stock material length_in length qty names]]
        cuts.each do |c|
          rows << [c.stock.name, Materials.label(c.material), c.length.round(4), Units.ft_in(c.length), c.qty, c.names.join("; ")]
        end
        rows.map { |r| r.map { |v| csv_field(v) }.join(",") }.join("\n") + "\n"
      end

      def write(dir)
        FileUtils.mkdir_p(dir)
        text = File.join(dir, "cut_list.txt")
        csv = File.join(dir, "cut_list.csv")
        File.write(text, to_text)
        File.write(csv, to_csv)
        [text, csv]
      end

      private

      # Try packing into each stock length that fits the longest cut and keep
      # whichever buys the least total length (ties go to shorter boards).
      def pack(lengths)
        oversize, fits = lengths.partition { |len| len > @stock_lengths.last }
        candidates = @stock_lengths.select { |l| fits.empty? || l >= fits.max }
        boards = candidates.map { |l| pack_into(fits, l) }.min_by { |bs| bs.sum(&:length) }
        { boards: boards.group_by(&:length).map { |l, bs| [l, bs.size] }.sort.to_h, oversize: oversize }
      end

      # First-fit decreasing into boards of one length, then shrink each board
      # to the shortest stock length that holds its cuts (the last needs no kerf).
      def pack_into(lengths, stock_length)
        boards = []
        lengths.sort.reverse_each do |len|
          board = boards.find { |b| b.length - consumed(b) >= len }
          boards << (board = Board.new(stock_length, [])) unless board
          board.cuts << len
        end
        boards.each { |b| b.length = @stock_lengths.find { |l| l >= consumed(b) - kerf - 1e-6 } }
      end

      def consumed(board)
        board.cuts.sum + kerf * board.cuts.size
      end

      def csv_field(value)
        s = value.to_s
        s =~ /[",\n]/ ? "\"#{s.gsub('"', '""')}\"" : s
      end
    end
  end
end
