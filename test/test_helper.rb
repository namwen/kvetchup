require "minitest/autorun"
require_relative "../lib/kvetchup"

module KvetchupTest
  include Kvetchup

  def assert_point(expected, actual, msg = nil)
    assert_equal Vec3.from(expected).round(4), Vec3.from(actual).round(4), msg
  end
end
