require "minitest/autorun"
require_relative "../lib/gemini/connection"
require_relative "../lib/gemini/response"

class TestConnection < Minitest::Test
  def setup
    @conn = Gemini::Connection.new
  end

  def test_resolve_absolute_url
    base = URI.parse("gemini://example.com/dir/page")
    assert_equal "gemini://other.com/path", @conn.resolve_url("gemini://other.com/path", base)
  end

  def test_resolve_absolute_path
    base = URI.parse("gemini://example.com:1965/dir/page")
    base.port = 1965
    resolved = @conn.resolve_url("/other/page", base)
    assert_equal "gemini://example.com/other/page", resolved
  end

  def test_resolve_absolute_path_nonstandard_port
    base = URI.parse("gemini://example.com/dir/page")
    base.port = 1966
    resolved = @conn.resolve_url("/other/page", base)
    assert_equal "gemini://example.com:1966/other/page", resolved
  end

  def test_resolve_relative_path
    base = URI.parse("gemini://example.com:1965/dir/page")
    base.port = 1965
    resolved = @conn.resolve_url("sibling", base)
    assert_equal "gemini://example.com/dir/sibling", resolved
  end

  def test_resolve_relative_nil_port
    base = URI.parse("gemini://gemi.dev/")
    resolved = @conn.resolve_url("stargate.gmi", base)
    assert_equal "gemini://gemi.dev/stargate.gmi", resolved
    URI.parse(resolved)
  end

  def test_resolve_protocol_relative
    base = URI.parse("gemini://example.com/page")
    resolved = @conn.resolve_url("//other.com/path", base)
    assert_equal "gemini://other.com/path", resolved
  end

  def test_resolve_http_url_unchanged
    base = URI.parse("gemini://example.com/page")
    assert_equal "https://example.com/page", @conn.resolve_url("https://example.com/page", base)
  end

  def test_fetch_connection_error
    assert_raises(Gemini::Connection::ConnectionError) do
      @conn.fetch("gemini://localhost:19650/nonexistent")
    end
  end
end
