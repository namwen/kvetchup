module Kvetchup
  Placement = Struct.new(:item, :transform) do
    # An anchor of the placed item, in the coordinates of whoever placed it.
    def anchor(name)
      transform.apply(item.anchor(name))
    end
  end

  CheckResult = Struct.new(:name, :status, :message, :path, keyword_init: true)

  # Base class for anything buildable from parts and other assemblies: a deck, a
  # bench, a whole yard. Subclasses declare params with defaults and implement
  # #build, which adds parts and sub-assemblies at positions in local coordinates.
  #
  #   class Slatted < Assembly
  #     params length: 6.ft, seat_height: 18.inch
  #     def build
  #       add Lumber.board("2x6", length, ...), at: [0, 0, seat_height - 1.5]
  #       anchor :back_center, [length / 2, depth, 0]
  #     end
  #   end
  class Assembly
    class << self
      def params(**defaults)
        own_defaults.merge!(defaults)
        defaults.each_key { |k| define_method(k) { @params[k] } }
      end

      def defaults
        inherited = superclass.respond_to?(:defaults) ? superclass.defaults : {}
        inherited.merge(own_defaults)
      end

      private

      def own_defaults
        @own_defaults ||= {}
      end
    end

    attr_reader :params, :placements

    def initialize(**overrides)
      known = self.class.defaults
      unknown = overrides.keys - known.keys
      unless unknown.empty?
        raise ArgumentError, "#{self.class.name}: unknown param(s) #{unknown.join(', ')}; known: #{known.keys.join(', ')}"
      end

      @params = known.merge(overrides)
      @placements = []
      @anchors = {}
      @checks = []
      build
    end

    def build; end

    def label
      self.class.name.split("::").last.gsub(/(?<=[a-z])(?=[A-Z])/, " ")
    end

    # Place a part or assembly. `at` is where it goes in this assembly's
    # coordinates; `align` names one of the item's anchors to put at that point
    # (default: the item's origin); `rotate` turns it about z, in degrees.
    def add(item, at: Vec3::ZERO, rotate: 0, align: nil)
      pivot = align ? item.anchor(align) : Vec3::ZERO
      transform = Transform.translation(at) * Transform.rotation_z(rotate) * Transform.translation(-pivot)
      placement = Placement.new(item, transform)
      @placements << placement
      placement
    end
    alias place add

    # anchor(:back_center, [x, y, z]) defines one; anchor(:back_center) reads it.
    def anchor(name, point = nil)
      return @anchors[name] = Vec3.from(point) if point

      @anchors.fetch(name) do
        raise KeyError, "#{label} has no anchor :#{name} (has: #{@anchors.keys.map(&:inspect).join(', ')})"
      end
    end

    def anchor_names
      @anchors.keys
    end

    # A named rule check. The block returns passed(msg), failed(msg) or warning(msg).
    def check(name, &block)
      @checks << [name, block]
    end

    # This assembly's checks plus those of every distinct sub-assembly.
    def check_results(path = [label])
      own = @checks.map do |name, block|
        status, message = instance_exec(&block)
        CheckResult.new(name: name, status: status, message: message, path: path.join(" › "))
      end
      children = placements.map(&:item).grep(Assembly).uniq
      own + children.flat_map { |child| child.check_results(path + [child.label]) }
    end

    # Yields every part with its transform into this assembly's coordinates,
    # once per placed instance.
    def each_part(transform = Transform::IDENTITY, &block)
      return enum_for(:each_part, transform) unless block

      placements.each do |pl|
        t = transform * pl.transform
        pl.item.is_a?(Part) ? yield(pl.item, t) : pl.item.each_part(t, &block)
      end
    end

    def parts
      each_part.map { |part, _| part }
    end

    # [min, max] corners of everything in this assembly.
    def bounds
      points = each_part.flat_map { |part, t| part.corners.map { |c| t.apply(c) } }
      return [Vec3::ZERO, Vec3::ZERO] if points.empty?

      [Vec3.new(*%i[x y z].map { |a| points.map(&a).min }),
       Vec3.new(*%i[x y z].map { |a| points.map(&a).max })]
    end

    # Assemblies of the same class with the same params share one SketchUp
    # component definition, so four identical benches are one bench edited once.
    def definition_key
      [self.class.name, params.sort_by { |k, _| k.to_s }.map { |k, v| [k, v.is_a?(Numeric) ? v.to_f.round(4) : v] }]
    end

    private

    def passed(message)
      [:ok, message]
    end

    def failed(message)
      [:fail, message]
    end

    def warning(message)
      [:warn, message]
    end
  end

  # A one-off arrangement of other things, with no params of its own. Design
  # files place things into one of these.
  class Composition < Assembly
    def initialize(name)
      @name = name
      super()
    end

    def label
      @name
    end

    def definition_key
      [:composition, object_id]
    end
  end
end
