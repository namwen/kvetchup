module Kvetchup
  # Private settings that stay out of git, read from ROOT/.env (KEY=value
  # lines; # starts a comment). A real environment variable with the same name
  # wins. SketchUp doesn't see your shell's variables, so .env is the normal
  # place for these. .env.example lists the keys.
  module Env
    class << self
      def [](key)
        ENV.fetch(key) { values[key] }
      end

      def values(path = File.join(ROOT, ".env"))
        return {} unless File.exist?(path)

        parse(File.read(path, encoding: "UTF-8"))
      end

      def parse(text)
        text.each_line.with_object({}) do |line, out|
          line = line.strip
          next if line.empty? || line.start_with?("#")

          key, value = line.split("=", 2)
          next if value.nil?

          out[key.strip] = value.strip.sub(/\A(["'])(.*)\1\z/, '\2')
        end
      end

      # The site's location for sun angles, or nil if .env doesn't set it.
      # Without one, SketchUp falls back to its default location.
      def site_location
        lat = self["KVETCHUP_SITE_LATITUDE"]
        lon = self["KVETCHUP_SITE_LONGITUDE"]
        return nil if lat.to_s.empty? || lon.to_s.empty?

        {
          city: self["KVETCHUP_SITE_CITY"].to_s,
          country: self["KVETCHUP_SITE_COUNTRY"].to_s,
          latitude: Float(lat),
          longitude: Float(lon),
          tz_offset: Float(self["KVETCHUP_SITE_TZ_OFFSET"] || 0),
        }
      end
    end
  end
end
