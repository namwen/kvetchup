# Length helpers. SketchUp already defines these on Numeric (returning Length,
# which behaves like a Float in inches); outside SketchUp we add plain versions.
class Numeric
  unless method_defined?(:inch)
    def inch; to_f; end
    def feet; to_f * 12; end
    def mm; to_f / 25.4; end
    def cm; to_f / 2.54; end
    def m; to_f / 0.0254; end
  end
  alias_method :ft, :feet unless method_defined?(:ft)
  alias_method :inches, :inch unless method_defined?(:inches)
end

module Kvetchup
  module Units
    SIXTEENTHS = 16

    # 141.5 => 11'-9 1/2"
    def self.ft_in(length)
      sign, n = split(length)
      feet, rem = n.divmod(12 * SIXTEENTHS)
      return sign + inches_part(rem, always_whole: false) if feet.zero?

      "#{sign}#{feet}'-#{inches_part(rem, always_whole: true)}"
    end

    # 16 => 16", 0.1875 => 3/16"
    def self.inches(length)
      sign, n = split(length)
      sign + inches_part(n, always_whole: false)
    end

    def self.split(length)
      x = length.to_f
      [x.negative? ? "-" : "", (x.abs * SIXTEENTHS).round]
    end

    # 8 => 1/2" (or 0 1/2" after feet), 0 => 0"
    def self.inches_part(sixteenths, always_whole:)
      whole, frac = sixteenths.divmod(SIXTEENTHS)
      parts = []
      parts << whole.to_s if whole.positive? || frac.zero? || always_whole
      if frac.positive?
        g = frac.gcd(SIXTEENTHS)
        parts << "#{frac / g}/#{SIXTEENTHS / g}"
      end
      "#{parts.join(' ')}\""
    end
    private_class_method :split, :inches_part
  end
end
