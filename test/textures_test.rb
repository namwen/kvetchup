require_relative "test_helper"
require "tmpdir"

Kvetchup.use :backyard

class TexturesTest < Minitest::Test
  include KvetchupTest

  def test_every_textured_material_names_a_known_texture
    Materials::TABLE.each do |key, info|
      next unless info[:texture]

      assert_includes Textures.names, info[:texture], "material #{key}"
    end
  end

  def test_grain_materials_have_a_texture
    Materials::TABLE.each do |key, info|
      assert info[:texture], "material #{key} sets grain: but has no texture" if info[:grain]
    end
  end

  def test_fence_lumber_uses_plain_grain_and_boards_use_board_texture
    parts = Backyard::Site.new.parts
    lumber, other = parts.select { |p| p.tag == Tags::FENCE }.partition(&:lumber?)
    assert lumber.all? { |p| p.material == :redwood }
    assert other.all? { |p| %i[fence lattice].include?(p.material) }
  end

  def test_maps_are_png_files_of_the_tile_size
    Dir.mktmpdir do |dir|
      Textures.names.each do |name|
        maps = Textures.maps(name, dir: dir)
        gen = Textures.generator(name)
        %i[color normal roughness].each do |kind|
          bytes = File.binread(maps[kind])
          assert_equal "\x89PNG\r\n\x1a\n".b, bytes[0, 8], "#{name} #{kind}"
          width, height = bytes[16, 8].unpack("NN")
          assert_equal gen::SIZE.map { |s| s * gen::PPI }, [width, height], "#{name} #{kind}"
        end
        assert_equal gen::SIZE, maps[:size]
      end
    end
  end

  def test_maps_are_reused_until_the_generator_changes
    Dir.mktmpdir do |dir|
      first = Textures.maps(:redwood_boards, dir: dir)
      stamp = File.mtime(first[:color])
      assert_equal first, Textures.maps(:redwood_boards, dir: dir)
      assert_equal stamp, File.mtime(first[:color])
    end
  end

  def test_tile_noise_wraps
    noise = Textures::TileNoise.new(3, 4, 4)
    assert_in_delta noise.at(0.1, 0.3), noise.at(1.1, 2.3), 1e-9
  end
end
