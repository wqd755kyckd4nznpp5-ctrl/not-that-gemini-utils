#!/usr/bin/env ruby

require "benchmark/ips"
require_relative "../../lib/gemini/parser"

def generate_gemini_content(num_lines)
  lines = []
  (num_lines).times do |i|
    case i % 10
    when 0
      lines << "# Heading #{i}"
    when 1..3
      lines << "Some text content on line #{i}"
    when 4
      lines << "=> gemini://example.com/page#{i} Link #{i}"
    when 5..6
      lines << "* List item #{i}"
    when 7
      lines << "> Quote line #{i}"
    when 8
      lines << "```"
    when 9
      lines << "Preformatted line"
    end
  end
  lines.join("\n")
end

puts "=== Gemini Parser Benchmarks ==="
puts

sizes = [500, 1000, 5000, 10000]

sizes.each do |size|
  content = generate_gemini_content(size)
  parser = Gemini::Parser.new
  
  puts "Parsing #{size} lines:"
  Benchmark.ips do |x|
    x.report("parse") do
      parser.parse(content)
    end
  end
  puts
end

puts "Parser performance on realistic gemini page:"
realistic = []
realistic << "# Welcome to Geminigarden"
realistic << ""
realistic << "Explore the Gemini protocol."
realistic << ""
10.times do |i|
  realistic << "=> gemini://example.com/links/#{i} Example #{i}"
end
realistic << ""
realistic << "## About"
realistic << "This is a test page"
realistic << ""
1000.times { |i| realistic << "Line of text #{i}" }

content = realistic.join("\n")
parser = Gemini::Parser.new

Benchmark.ips do |x|
  x.report("realistic page") do
    parser.parse(content)
  end
end
