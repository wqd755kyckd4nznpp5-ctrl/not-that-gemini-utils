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

puts "=== COMPREHENSIVE PERFORMANCE COMPARISON ==="
puts
puts "Rendering 5000 lines:"
puts

content = generate_content(5000)
renderer = TUI::PageRenderer.new
search = TUI::Search.new

puts "Without search active:"
Benchmark.ips do |x|
  x.report("render") { renderer.render(content, 80, search: nil) }
end
puts

search.search("line", content)
puts "With search active (searching for 'line'):"
Benchmark.ips do |x|
  x.report("render") { renderer.render(content, 80, search: search) }
end
puts

puts "Search index building + rendering pipeline:"
Benchmark.ips do |x|
  x.report("full pipeline") do
    search.search("line", content)
    renderer.render(content, 80, search: search)
  end
end
