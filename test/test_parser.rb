require "minitest/autorun"
require_relative "../lib/gemini/parser"

class TestParser < Minitest::Test
  def setup
    @parser = Gemini::Parser.new
  end

  def test_plain_text
    lines = @parser.parse("hello world")
    assert_equal 1, lines.length
    assert_instance_of Gemini::TextLine, lines[0]
    assert_equal "hello world", lines[0].text
  end

  def test_empty_line
    lines = @parser.parse("")
    assert_equal 0, lines.length
  end

  def test_blank_line
    lines = @parser.parse("\n")
    assert_equal 1, lines.length
    assert_instance_of Gemini::TextLine, lines[0]
    assert_equal "", lines[0].text
  end

  def test_link_with_label
    lines = @parser.parse("=> gemini://example.com Example Site")
    assert_equal 1, lines.length
    assert_instance_of Gemini::LinkLine, lines[0]
    assert_equal "gemini://example.com", lines[0].url
    assert_equal "Example Site", lines[0].label
  end

  def test_link_without_label
    lines = @parser.parse("=> gemini://example.com")
    assert_equal 1, lines.length
    assert_instance_of Gemini::LinkLine, lines[0]
    assert_equal "gemini://example.com", lines[0].url
    assert_equal "gemini://example.com", lines[0].label
  end

  def test_link_gemini_detection
    gemini = Gemini::LinkLine.new("gemini://example.com", "test")
    relative = Gemini::LinkLine.new("/path/to/page", "test")
    http = Gemini::LinkLine.new("https://example.com", "test")

    assert gemini.gemini?
    assert relative.gemini?
    refute http.gemini?
  end

  def test_link_external_detection
    http = Gemini::LinkLine.new("https://example.com", "test")
    gemini = Gemini::LinkLine.new("gemini://example.com", "test")
    relative = Gemini::LinkLine.new("/page", "test")

    assert http.external?
    refute gemini.external?
    refute relative.external?
  end

  def test_link_image_detection
    png = Gemini::LinkLine.new("image.png", "pic")
    jpg = Gemini::LinkLine.new("photo.jpg", "pic")
    gif = Gemini::LinkLine.new("anim.gif", "pic")
    svg = Gemini::LinkLine.new("icon.SVG", "pic")
    txt = Gemini::LinkLine.new("file.txt", "doc")

    assert png.image?
    assert jpg.image?
    assert gif.image?
    assert svg.image?
    refute txt.image?
  end

  def test_heading_level_1
    lines = @parser.parse("# Hello World")
    assert_equal 1, lines.length
    assert_instance_of Gemini::HeadingLine, lines[0]
    assert_equal 1, lines[0].level
    assert_equal "Hello World", lines[0].text
  end

  def test_heading_level_2
    lines = @parser.parse("## Sub Heading")
    assert_equal 1, lines.length
    assert_instance_of Gemini::HeadingLine, lines[0]
    assert_equal 2, lines[0].level
    assert_equal "Sub Heading", lines[0].text
  end

  def test_heading_level_3
    lines = @parser.parse("### Third Level")
    assert_equal 1, lines.length
    assert_instance_of Gemini::HeadingLine, lines[0]
    assert_equal 3, lines[0].level
    assert_equal "Third Level", lines[0].text
  end

  def test_list_item
    lines = @parser.parse("* item one")
    assert_equal 1, lines.length
    assert_instance_of Gemini::ListItemLine, lines[0]
    assert_equal "item one", lines[0].text
  end

  def test_quote
    lines = @parser.parse("> quoted text")
    assert_equal 1, lines.length
    assert_instance_of Gemini::QuoteLine, lines[0]
    assert_equal "quoted text", lines[0].text
  end

  def test_preformatted_block
    input = "```alt text\nhello\nworld\n```"
    lines = @parser.parse(input)
    assert_equal 1, lines.length
    assert_instance_of Gemini::PreformattedBlock, lines[0]
    assert_equal "hello\nworld", lines[0].text
    assert_equal "alt text", lines[0].alt_text
  end

  def test_preformatted_block_no_alt
    input = "```\ncode here\n```"
    lines = @parser.parse(input)
    assert_equal 1, lines.length
    assert_instance_of Gemini::PreformattedBlock, lines[0]
    assert_equal "code here", lines[0].text
    assert_equal "", lines[0].alt_text
  end

  def test_preformatted_preserves_content
    input = "```\n=> not a link\n# not a heading\n* not a list\n```"
    lines = @parser.parse(input)
    assert_equal 1, lines.length
    assert_instance_of Gemini::PreformattedBlock, lines[0]
    assert_includes lines[0].text, "=> not a link"
    assert_includes lines[0].text, "# not a heading"
  end

  def test_unclosed_preformatted
    input = "```\nunclosed block"
    lines = @parser.parse(input)
    assert_equal 1, lines.length
    assert_instance_of Gemini::PreformattedBlock, lines[0]
    assert_equal "unclosed block", lines[0].text
  end

  def test_mixed_content
    input = <<~GEMINI
      # Welcome
      Hello there.
      => gemini://example.com Visit
      * item 1
      * item 2
      > a quote
    GEMINI

    lines = @parser.parse(input)
    assert_instance_of Gemini::HeadingLine, lines[0]
    assert_instance_of Gemini::TextLine, lines[1]
    assert_instance_of Gemini::LinkLine, lines[2]
    assert_instance_of Gemini::ListItemLine, lines[3]
    assert_instance_of Gemini::ListItemLine, lines[4]
    assert_instance_of Gemini::QuoteLine, lines[5]
  end

  def test_multiple_links_numbered_correctly
    input = <<~GEMINI
      => gemini://a.com A
      => gemini://b.com B
      => gemini://c.com C
    GEMINI

    lines = @parser.parse(input)
    links = lines.select { |l| l.is_a?(Gemini::LinkLine) }
    assert_equal 3, links.length
    assert_equal "gemini://a.com", links[0].url
    assert_equal "gemini://b.com", links[1].url
    assert_equal "gemini://c.com", links[2].url
  end

  def test_link_with_extra_whitespace
    lines = @parser.parse("=>   gemini://example.com    Spaced  Label  ")
    assert_instance_of Gemini::LinkLine, lines[0]
    assert_equal "gemini://example.com", lines[0].url
    assert_equal "Spaced  Label", lines[0].label
  end
end
