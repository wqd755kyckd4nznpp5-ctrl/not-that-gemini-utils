#!/usr/bin/env ruby

require "benchmark/ips"
require_relative "../../lib/gemini/parser"
require_relative "../../lib/tui/search"
require_relative "../../lib/tui/ansi"

# Generate test content of varying sizes
def generate_content(num_lines)
  lines = []
  words = ["ruby", "gemini", "protocol", "terminal", "performance", "optimization",
           "search", "highlighting", "navigation", "bubbletea"]
  
  num_lines.times do |i|
    case i % 10
    when 0..4
      lines << Gemini::TextLine.new("Line #{i}: #{words.sample} #{words.sample} #{words.sample}")
    when 5..7
      lines << Gemini::HeadingLine.new(2, "Heading #{i}")
    when 8
      lines << Gemini::LinkLine.new("link#{i}", "Label #{words.sample}")
    else
      lines << Gemini::ListItemLine.new("Item #{i}")
    end
  end
  lines
end

# Generate styled text with ANSI codes
def generate_styled_text(length)
  parts = []
  colors = ["\e[31m", "\e[32m", "\e[33m", "\e[34m", "\e[0m"]
  
  (length / 50).times do
    parts << colors.sample
    parts << "word " * 10
  end
  parts.join
end

puts "=== Search Highlighting Benchmarks ==="
puts

# Benchmark 1: Search index building
puts "Benchmark 1: Search.search() - building index"
sizes = [1000, 5000, 10000]

sizes.each do |size|
  content = generate_content(size)
  search = TUI::Search.new
  
  Benchmark.ips do |x|
    x.report("#{size} lines") do
      search.search("ruby", content)
    end
  end
  puts
end

# Benchmark 2: ANSI parsing and highlighting
puts "Benchmark 2: Search.highlight() - ANSI parsing"
search = TUI::Search.new
sizes = [1000, 5000, 10000]

sizes.each do |size|
  search_term = "test"
  search.search(search_term, [Gemini::TextLine.new("test" * 100)])
  
  styled_text = generate_styled_text(size)
  
  Benchmark.ips do |x|
    x.report("#{size} chars") do
      search.highlight(styled_text, display_line: 0)
    end
  end
  puts
end

# Benchmark 3: Full search pipeline (index + highlight)
puts "Benchmark 3: Full search pipeline (index + highlight)"
content_sizes = [1000, 5000]

content_sizes.each do |size|
  puts "With #{size} lines of content:"
  
  content = generate_content(size)
  search = TUI::Search.new
  
  Benchmark.ips do |x|
    x.report("search term") do
      search.search("ruby", content)
      styled = "\e[32m#{content.first.text}\e[0m"
      search.highlight(styled, display_line: 0)
    end
  end
  puts
end
