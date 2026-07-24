require "minitest/autorun"
require_relative "../lib/gemini/response"

class TestResponse < Minitest::Test
  def test_success
    r = Gemini::Response.new(20, "text/gemini", "body")
    assert r.success?
    refute r.redirect?
    refute r.failure?
    refute r.input?
  end

  def test_redirect
    r = Gemini::Response.new(30, "gemini://other.com")
    assert r.redirect?
    refute r.success?
  end

  def test_permanent_redirect
    r = Gemini::Response.new(31, "gemini://new.com")
    assert r.redirect?
  end

  def test_input
    r = Gemini::Response.new(10, "Enter search term")
    assert r.input?
    refute r.success?
  end

  def test_failure
    r = Gemini::Response.new(51, "Not Found")
    assert r.failure?
    refute r.success?
  end

  def test_gemini_content
    r = Gemini::Response.new(20, "text/gemini; charset=utf-8", "# Hello")
    assert r.gemini_content?
    assert r.text_content?
  end

  def test_text_content
    r = Gemini::Response.new(20, "text/plain", "hello")
    assert r.text_content?
    refute r.gemini_content?
  end

  def test_non_text_content
    r = Gemini::Response.new(20, "image/png", "binary")
    refute r.text_content?
    refute r.gemini_content?
  end

  def test_status_descriptions
    assert_equal "Success", Gemini::Response.new(20, "").status_description
    assert_equal "Not Found", Gemini::Response.new(51, "").status_description
    assert_equal "Temporary Redirect", Gemini::Response.new(30, "").status_description
    assert_equal "Input Required", Gemini::Response.new(10, "").status_description
    assert_equal "Server Unavailable", Gemini::Response.new(41, "").status_description
    assert_equal "Gone", Gemini::Response.new(52, "").status_description
  end

  def test_all_status_codes
    [10, 11, 20, 30, 31, 40, 41, 42, 43, 44, 50, 51, 52, 53, 59, 60, 61, 62].each do |code|
      r = Gemini::Response.new(code, "")
      refute_match(/Unknown/, r.status_description, "Status #{code} should have a description")
    end
  end

  def test_unknown_status
    r = Gemini::Response.new(99, "")
    assert_match(/Unknown/, r.status_description)
  end

  def test_body_storage
    r = Gemini::Response.new(20, "text/gemini", "line1\nline2")
    assert_equal "line1\nline2", r.body
  end

  def test_empty_body_default
    r = Gemini::Response.new(20, "text/gemini")
    assert_equal "", r.body
  end
end
