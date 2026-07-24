require "minitest/autorun"
require_relative "../lib/gemini/parser"
require_relative "../lib/tui/page_renderer"

class TestPageRenderer < Minitest::Test
  def setup
    @parser = Gemini::Parser.new
    @renderer = TUI::PageRenderer.new
  end

  def test_renders_text
    lines = @parser.parse("Hello world")
    output = @renderer.render(lines, 80)
    refute_empty output
  end

  def test_collects_links
    input = <<~GEMINI
      => gemini://a.com A
      Some text
      => gemini://b.com B
      => https://c.com C
    GEMINI

    lines = @parser.parse(input)
    @renderer.render(lines, 80)

    assert_equal 3, @renderer.links.length
    assert_equal "gemini://a.com", @renderer.links[0].url
    assert_equal "gemini://b.com", @renderer.links[1].url
    assert_equal "https://c.com", @renderer.links[2].url
  end

  def test_link_numbers_sequential
    input = <<~GEMINI
      => gemini://a.com A
      => gemini://b.com B
      => gemini://c.com C
    GEMINI

    lines = @parser.parse(input)
    output = @renderer.render(lines, 80)

    assert_match(/\[1\]/, output)
    assert_match(/\[2\]/, output)
    assert_match(/\[3\]/, output)
  end

  def test_renders_headings
    lines = @parser.parse("# Big Title")
    output = @renderer.render(lines, 80)
    refute_empty output
  end

  def test_renders_preformatted
    input = "```\ncode block\nmore code\n```"
    lines = @parser.parse(input)
    output = @renderer.render(lines, 80)
    refute_empty output
  end

  def test_renders_list_items
    lines = @parser.parse("* item one")
    output = @renderer.render(lines, 80)
    refute_empty output
  end

  def test_renders_quotes
    lines = @parser.parse("> quoted text")
    output = @renderer.render(lines, 80)
    refute_empty output
  end

  def test_link_navigator_initialized_with_links
    input = <<~GEMINI
      => gemini://a.com A
      => gemini://b.com B
    GEMINI

    lines = @parser.parse(input)
    @renderer.render(lines, 80)

    assert_equal 2, @renderer.links.length
  end

  def test_empty_content
    lines = @parser.parse("")
    output = @renderer.render(lines, 80)
    refute_nil output
  end

  def test_render_is_deterministic
    lines = @parser.parse("Hello world")
    first = @renderer.render(lines, 80)
    second = @renderer.render(lines, 80)
    assert_equal first, second
  end

  def test_highlighted_links_rendered_differently
    input = <<~GEMINI
      => gemini://a.com A
      => gemini://b.com B
      => gemini://c.com C
      => gemini://d.com D
      => gemini://e.com E
      => gemini://f.com F
      => gemini://g.com G
      => gemini://h.com H
      => gemini://i.com I
      => gemini://j.com J
      => gemini://k.com K
    GEMINI

    lines = @parser.parse(input)
    plain = @renderer.render(lines, 80, highlighted_links: [])
    highlighted = @renderer.render(lines, 80, highlighted_links: [1, 10])

    refute_equal plain, highlighted
  end

  def test_mixed_link_types_rendered
    input = <<~GEMINI
      => gemini://a.com Gemini Link
      => https://b.com External Link
      => image.png Image Link
    GEMINI

    lines = @parser.parse(input)
    output = @renderer.render(lines, 80)

    assert_match(/EXT/, output)
    assert_match(/IMG/, output)
  end
end
