#!/usr/bin/env ruby

require "benchmark/ips"
require_relative "../../lib/gemini/parser"
require_relative "../../lib/tui/page_renderer"
require_relative "../../lib/tui/search"

def generate_content(num_lines)
  lines = []
  (num_lines).times do |i|
    case i % 10
    when 0..4
      lines << Gemini::TextLine.new("This is a text line #{i} with some content to render")
    when 5..7
      lines << Gemini::HeadingLine.new(2, "Heading #{i}")
    when 8
      lines << Gemini::LinkLine.new("gemini://example.com/#{i}", "Link #{i}")
    else
      lines << Gemini::ListItemLine.new("List item #{i}")
    end
  end
  lines
end

puts "=== Page Rendering Benchmarks ==="
puts

sizes = [500, 1000, 5000]

sizes.each do |size|
  content = generate_content(size)
  renderer = TUI::PageRenderer.new
  search = TUI::Search.new
  
  puts "Rendering #{size} lines:"
  Benchmark.ips do |x|
    x.report("render without search") do
      renderer.render(content, 80, search: nil)
    end
  end
  puts
  
  search.search("line", content)
  Benchmark.ips do |x|
    x.report("render with search active") do
      renderer.render(content, 80, search: search)
    end
  end
  puts
end

puts "Rendering cache effectiveness (same content, different widths):"
content = generate_content(1000)
renderer = TUI::PageRenderer.new

Benchmark.ips do |x|
  x.report("render at width 80") do
    renderer.render(content, 80)
  end
  
  x.report("render at width 100") do
    renderer.render(content, 100)
  end
end
