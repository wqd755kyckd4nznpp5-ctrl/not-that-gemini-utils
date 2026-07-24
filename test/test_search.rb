require "minitest/autorun"
require_relative "../lib/gemini/parser"
require_relative "../lib/tui/search"

class TestSearch < Minitest::Test
  def setup
    @search = TUI::Search.new
    @parser = Gemini::Parser.new
  end

  def test_initial_state
    refute @search.active?
    refute @search.no_matches?
    assert_equal "", @search.term
    assert_equal 0, @search.match_count
    assert_nil @search.current_line
    assert_equal "", @search.position_label
  end

  def test_search_finds_text
    lines = @parser.parse("hello\nworld\nhello again")
    @search.search("hello", lines)

    assert @search.active?
    assert_equal 2, @search.match_count
    assert_equal 0, @search.current_line
  end

  def test_search_case_insensitive
    lines = @parser.parse("Hello World\nGOODBYE")
    @search.search("hello", lines)

    assert @search.active?
    assert_equal 1, @search.match_count
  end

  def test_search_no_matches
    lines = @parser.parse("hello\nworld")
    @search.search("foobar", lines)

    refute @search.active?
    assert @search.no_matches?
    assert_equal 0, @search.match_count
  end

  def test_search_empty_term
    lines = @parser.parse("hello")
    @search.search("", lines)

    refute @search.active?
    refute @search.no_matches?
  end

  def test_next_match_wraps
    lines = @parser.parse("aaa\nbbb\naaa")
    @search.search("aaa", lines)

    assert_equal 0, @search.current_line
    line = @search.next_match
    assert_equal 2, line
    line = @search.next_match
    assert_equal 0, line
  end

  def test_prev_match_wraps
    lines = @parser.parse("aaa\nbbb\naaa")
    @search.search("aaa", lines)

    assert_equal 0, @search.current_line
    line = @search.prev_match
    assert_equal 2, line
    line = @search.prev_match
    assert_equal 0, line
  end

  def test_next_match_no_matches
    lines = @parser.parse("hello")
    @search.search("zzz", lines)
    assert_nil @search.next_match
  end

  def test_prev_match_no_matches
    lines = @parser.parse("hello")
    @search.search("zzz", lines)
    assert_nil @search.prev_match
  end

  def test_position_label
    lines = @parser.parse("aaa\nbbb\naaa\nccc\naaa")
    @search.search("aaa", lines)

    assert_equal "[1/3]", @search.position_label
    @search.next_match
    assert_equal "[2/3]", @search.position_label
    @search.next_match
    assert_equal "[3/3]", @search.position_label
  end

  def test_position_label_inactive
    assert_equal "", @search.position_label
  end

  def test_clear
    lines = @parser.parse("hello world")
    @search.search("hello", lines)
    assert @search.active?

    @search.clear
    refute @search.active?
    assert_equal "", @search.term
    assert_equal 0, @search.match_count
  end

  def test_search_in_links
    lines = @parser.parse("=> gemini://example.com Example Site\nplain text")
    @search.search("example", lines)

    assert @search.active?
    assert_equal 1, @search.match_count
    assert_equal 0, @search.current_line
  end

  def test_search_in_link_url
    lines = @parser.parse("=> gemini://foobar.com My Link\nplain text")
    @search.search("foobar", lines)

    assert @search.active?
    assert_equal 1, @search.match_count
  end

  def test_search_in_headings
    lines = @parser.parse("# Welcome\nsome text\n## Another Heading")
    @search.search("heading", lines)

    assert @search.active?
    assert_equal 1, @search.match_count
    assert_equal 2, @search.current_line
  end

  def test_search_in_list_items
    lines = @parser.parse("text\n* first item\n* second item")
    @search.search("second", lines)

    assert @search.active?
    assert_equal 1, @search.match_count
    assert_equal 2, @search.current_line
  end

  def test_search_in_quotes
    lines = @parser.parse("text\n> quoted wisdom")
    @search.search("wisdom", lines)

    assert @search.active?
    assert_equal 1, @search.match_count
  end

  def test_search_in_preformatted
    input = "text\n```\ncode with target\nmore code\n```"
    lines = @parser.parse(input)
    @search.search("target", lines)

    assert @search.active?
    assert_equal 1, @search.match_count
  end

  def test_preformatted_block_line_offset
    input = "first\n```\nline1\nline2\nline3\n```\nlast"
    lines = @parser.parse(input)
    @search.search("last", lines)

    assert @search.active?
    assert_equal 1, @search.match_count
    assert_equal 4, @search.current_line
  end

  def test_matches_line_predicate
    lines = @parser.parse("hello\nworld")
    @search.search("hello", lines)

    assert @search.matches_line?(lines[0])
    refute @search.matches_line?(lines[1])
  end

  def test_matches_line_empty_term
    lines = @parser.parse("hello")
    refute @search.matches_line?(lines[0])
  end

  def test_sequential_searches_replace
    lines = @parser.parse("aaa\nbbb\nccc")
    @search.search("aaa", lines)
    assert_equal 1, @search.match_count

    @search.search("bbb", lines)
    assert_equal 1, @search.match_count
    assert_equal "bbb", @search.term
  end

  def test_single_match_next_stays
    lines = @parser.parse("only match here")
    @search.search("match", lines)

    assert_equal 0, @search.current_line
    @search.next_match
    assert_equal 0, @search.current_line
  end

  def test_multiple_matches_on_same_line
    lines = @parser.parse("ab cd ab")
    @search.search("ab", lines)

    assert_equal 2, @search.match_count
    assert_equal 0, @search.current_line
    @search.next_match
    assert_equal 0, @search.current_line
    assert_equal "[2/2]", @search.position_label
  end

  def test_highlight_wraps_matches
    @search.search("world", @parser.parse("hello world"))
    result = @search.highlight("hello world")
    assert_includes result, "world"
    assert_includes result, "hello "
    assert_includes result, TUI::Search::HIGHLIGHT_INACTIVE
  end

  def test_highlight_case_insensitive
    @search.search("hello", @parser.parse("HELLO"))
    result = @search.highlight("HELLO there")
    assert_includes result, TUI::Search::HIGHLIGHT_INACTIVE
  end

  def test_highlight_multiple_occurrences_inactive
    @search.search("ab", @parser.parse("ab cd ab"))
    result = @search.highlight("ab cd ab", display_line: 99)
    parts = result.split(TUI::Search::HIGHLIGHT_INACTIVE)
    assert_equal 3, parts.length
  end

  def test_highlight_active_occurrence
    @search.search("ab", @parser.parse("ab cd ab"))
    result = @search.highlight("ab cd ab", display_line: 0)
    assert_includes result, TUI::Search::HIGHLIGHT_ACTIVE
    assert_includes result, TUI::Search::HIGHLIGHT_INACTIVE
  end

  def test_highlight_active_moves_with_next
    @search.search("ab", @parser.parse("ab cd ab"))
    r1 = @search.highlight("ab cd ab", display_line: 0)
    first_active_pos = r1.index(TUI::Search::HIGHLIGHT_ACTIVE)
    first_inactive_pos = r1.index(TUI::Search::HIGHLIGHT_INACTIVE)
    assert first_active_pos < first_inactive_pos

    @search.next_match
    r2 = @search.highlight("ab cd ab", display_line: 0)
    second_active_pos = r2.index(TUI::Search::HIGHLIGHT_ACTIVE)
    second_inactive_pos = r2.index(TUI::Search::HIGHLIGHT_INACTIVE)
    assert second_inactive_pos < second_active_pos
  end

  def test_highlight_no_term
    result = @search.highlight("hello world")
    assert_equal "hello world", result
  end

  def test_highlight_no_match_in_text
    @search.search("zzz", @parser.parse("hello"))
    result = @search.highlight("hello world")
    assert_equal "hello world", result
  end

  def test_highlight_special_regex_chars
    @search.search("a.b", @parser.parse("a.b"))
    result = @search.highlight("a.b and axb")
    assert_includes result, "a.b"
    refute_includes result, "#{TUI::Search::HIGHLIGHT_INACTIVE}axb"
  end

  def test_highlight_with_embedded_ansi
    @search.search("hello", @parser.parse("hello"))
    styled = "\e[38;2;200;177;255mhello world\e[0m"
    result = @search.highlight(styled)
    assert_includes result, TUI::Search::HIGHLIGHT_INACTIVE
    refute_equal styled, result
  end

  def test_highlight_ansi_between_chars
    @search.search("ab", @parser.parse("ab"))
    styled = "a\e[1mb\e[0m"
    result = @search.highlight(styled)
    assert_includes result, TUI::Search::HIGHLIGHT_INACTIVE
  end

  def test_highlight_per_char_ansi
    @search.search("Hi", @parser.parse("Hi"))
    styled = "\e[4mH\e[0m\e[4mi\e[0m\e[4m!\e[0m"
    result = @search.highlight(styled)
    assert_includes result, TUI::Search::HIGHLIGHT_INACTIVE
  end

  def test_highlight_preserves_ansi_in_match
    @search.search("ab", @parser.parse("ab"))
    styled = "\e[31ma\e[0m\e[31mb\e[0m\e[31mc\e[0m"
    result = @search.highlight(styled)
    assert_includes result, TUI::Search::HIGHLIGHT_INACTIVE
    assert_includes result, "a"
    assert_includes result, "b"
  end
end
