require "minitest/autorun"
require_relative "../lib/tui/ansi"

class TestAnsi < Minitest::Test
  def test_strip_plain_string
    assert_equal "hello", TUI::Ansi.strip("hello")
  end

  def test_strip_single_escape
    assert_equal "hello", TUI::Ansi.strip("\e[31mhello\e[0m")
  end

  def test_strip_multiple_escapes
    assert_equal "ab", TUI::Ansi.strip("\e[1ma\e[0m\e[32mb\e[0m")
  end

  def test_strip_256_color
    assert_equal "text", TUI::Ansi.strip("\e[38;5;208mtext\e[0m")
  end

  def test_strip_truecolor
    assert_equal "text", TUI::Ansi.strip("\e[38;2;200;177;255mtext\e[0m")
  end

  def test_strip_empty_string
    assert_equal "", TUI::Ansi.strip("")
  end

  def test_strip_no_escapes
    assert_equal "plain text", TUI::Ansi.strip("plain text")
  end

  def test_segments_plain_string
    result = TUI::Ansi.segments("hi")
    assert_equal [{ char: "h" }, { char: "i" }], result
  end

  def test_segments_escape_sequence
    result = TUI::Ansi.segments("\e[31mA\e[0m")
    assert_equal 3, result.length
    assert_equal "\e[31m", result[0][:escape]
    assert_equal "A", result[1][:char]
    assert_equal "\e[0m", result[2][:escape]
  end

  def test_segments_empty_string
    assert_equal [], TUI::Ansi.segments("")
  end

  def test_segments_interleaved
    result = TUI::Ansi.segments("a\e[1mb\e[0mc")
    chars = result.filter_map { |s| s[:char] }
    escapes = result.filter_map { |s| s[:escape] }
    assert_equal %w[a b c], chars
    assert_equal ["\e[1m", "\e[0m"], escapes
  end

  def test_segments_round_trip
    original = "\e[31mhello\e[0m world"
    segs = TUI::Ansi.segments(original)
    rebuilt = segs.map { |s| s[:escape] || s[:char] }.join
    assert_equal original, rebuilt
  end

  def test_segments_per_char_escapes
    styled = "\e[4mH\e[0m\e[4mi\e[0m"
    result = TUI::Ansi.segments(styled)
    chars = result.filter_map { |s| s[:char] }
    assert_equal %w[H i], chars
  end

  def test_sgr_pattern_matches_reset
    assert_match TUI::Ansi::SGR_PATTERN, "\e[0m"
  end

  def test_sgr_pattern_matches_complex
    assert_match TUI::Ansi::SGR_PATTERN, "\e[38;2;255;128;0m"
  end
end
