module Kvetchup
  module Reports
    module Checks
      ICONS = { ok: "✓", warn: "!", fail: "✗" }.freeze

      def self.to_text(results)
        lines = ["CHECKS"]
        lines << "  (none defined)" if results.empty?
        results.each { |r| lines << "  #{ICONS[r.status]} #{r.name} [#{r.path}]: #{r.message}" }
        lines.join("\n") + "\n"
      end

      def self.failed?(results)
        results.any? { |r| r.status == :fail }
      end
    end

    # Write the cut list and checks for a design into its build folder.
    def self.write_all(design)
      paths = CutList.new(design.root).write(design.build_dir)
      checks = File.join(design.build_dir, "checks.txt")
      File.write(checks, Checks.to_text(design.root.check_results))
      paths + [checks]
    end
  end
end
