require "minitest/autorun"
require_relative "../lib/gemini/parser"
require_relative "../lib/tui/link_navigator"

class TestLinkNavigator < Minitest::Test
  def setup
    @nav = TUI::LinkNavigator.new
  end

  def make_links(count)
    count.times.map { |i| Gemini::LinkLine.new("gemini://#{i}.com", "Link #{i + 1}") }
  end

  def test_initial_state
    refute @nav.active?
    assert_empty @nav.highlighted_indices
    assert_equal "", @nav.prefix
  end

  def test_single_digit_unique_match
    @nav.set_links(make_links(5))
    result = @nav.append_digit(3)
    assert_equal [:navigate, 3], result
  end

  def test_single_digit_ambiguous
    @nav.set_links(make_links(15))
    result = @nav.append_digit(1)
    assert_equal :filtering, result
    assert @nav.active?
    assert_includes @nav.highlighted_indices, 1
    assert_includes @nav.highlighted_indices, 10
    assert_includes @nav.highlighted_indices, 11
    assert_includes @nav.highlighted_indices, 12
    assert_includes @nav.highlighted_indices, 13
    assert_includes @nav.highlighted_indices, 14
    assert_includes @nav.highlighted_indices, 15
  end

  def test_two_digit_navigation
    @nav.set_links(make_links(15))
    @nav.append_digit(1)
    result = @nav.append_digit(2)
    assert_equal [:navigate, 12], result
  end

  def test_two_digit_still_ambiguous
    @nav.set_links(make_links(125))
    @nav.append_digit(1)
    result = @nav.append_digit(2)
    assert_equal :filtering, result
    assert_includes @nav.highlighted_indices, 12
    assert_includes @nav.highlighted_indices, 120
    assert_includes @nav.highlighted_indices, 121
  end

  def test_three_digit_navigation
    @nav.set_links(make_links(125))
    @nav.append_digit(1)
    @nav.append_digit(2)
    result = @nav.append_digit(4)
    assert_equal [:navigate, 124], result
  end

  def test_no_match
    @nav.set_links(make_links(5))
    result = @nav.append_digit(9)
    assert_equal :no_match, result
  end

  def test_reset
    @nav.set_links(make_links(15))
    @nav.append_digit(1)
    assert @nav.active?

    @nav.reset
    refute @nav.active?
    assert_empty @nav.highlighted_indices
  end

  def test_highlighted_check
    @nav.set_links(make_links(15))
    @nav.append_digit(1)

    assert @nav.highlighted?(1)
    assert @nav.highlighted?(10)
    assert @nav.highlighted?(15)
    refute @nav.highlighted?(2)
    refute @nav.highlighted?(9)
  end

  def test_set_links_resets_state
    @nav.set_links(make_links(15))
    @nav.append_digit(1)
    assert @nav.active?

    @nav.set_links(make_links(5))
    refute @nav.active?
    assert_empty @nav.highlighted_indices
  end

  def test_exact_match_with_prefix_subset
    @nav.set_links(make_links(9))
    result = @nav.append_digit(5)
    assert_equal [:navigate, 5], result
  end

  def test_digit_zero_after_prefix
    @nav.set_links(make_links(20))
    @nav.append_digit(1)
    result = @nav.append_digit(0)
    assert_equal [:navigate, 10], result
  end

  def test_example_from_spec
    @nav.set_links(make_links(130))

    result = @nav.append_digit(1)
    assert_equal :filtering, result
    assert @nav.highlighted?(1)
    assert @nav.highlighted?(10)
    assert @nav.highlighted?(11)
    assert @nav.highlighted?(124)

    @nav.reset
    @nav.append_digit(1)
    result = @nav.append_digit(1)
    assert_equal :filtering, result
    assert @nav.highlighted?(11)
    assert @nav.highlighted?(110)
    refute @nav.highlighted?(1)
    refute @nav.highlighted?(12)
  end
end
