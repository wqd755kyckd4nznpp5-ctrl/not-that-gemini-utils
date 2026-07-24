#!/usr/bin/env ruby

require "benchmark"
require_relative "../../lib/gemini/parser"
require_relative "../../lib/tui/page_renderer"
require_relative "../../lib/tui/search"
require_relative "../../lib/tui/link_navigator"

def generate_content(num_lines)
  lines = []
  (num_lines).times do |i|
    case i % 10
    when 0..4
      lines << Gemini::TextLine.new("Line #{i}: text content")
    when 5..7
      lines << Gemini::HeadingLine.new(2, "Heading #{i}")
    when 8
      lines << Gemini::LinkLine.new("gemini://example.com/#{i}", "Link #{i}")
    else
      lines << Gemini::ListItemLine.new("Item #{i}")
    end
  end
  lines
end

puts "=== Keystroke-to-Render Pipeline Benchmarks ==="
puts

# Simulate the full pipeline: keystroke -> search update -> render
content = generate_content(5000)
renderer = TUI::PageRenderer.new
search = TUI::Search.new
nav = TUI::LinkNavigator.new

# Setup initial state
search.search("initial", content)
rendered = renderer.render(content, 80, search: search)

puts "Full pipeline: keystroke -> search update -> render (5000 lines)"
puts

# Simulate typing a search term character by character
terms = ["g", "ge", "gem", "gemi", "gemin", "gemini"]

terms.each do |term|
  Benchmark.bm(20) do |x|
    x.report("search '#{term}' + render") do
      search.search(term, content)
      renderer.render(content, 80, search: search, highlighted_links: [])
    end
  end
  puts
end

puts "Link navigation pipeline (incremental selection)"
content_with_links = generate_content(100)
nav = TUI::LinkNavigator.new

Benchmark.bm(20) do |x|
  x.report("append digit to navigator") do
    nav.append_digit(1)
    nav.clear
  end
end
