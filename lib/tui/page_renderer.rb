require_relative "styles"

begin
  require "rouge"
  ROUGE_AVAILABLE = true
rescue LoadError
  ROUGE_AVAILABLE = false
end

module TUI
  class PageRenderer
    attr_reader :links

    def initialize
      @links = []
      @search = nil
      @display_line = 0
      @base_content_cache = []
      @base_content_cache_key = nil
    end

    def render(parsed_lines, width, search: nil, highlighted_links: [])
      @search = search
      @highlighted_links = highlighted_links
      @links = []
      link_number = 0
      @display_line = 0

      highlights_key = highlighted_links.sort.join(",").freeze
      cache_key = [parsed_lines.object_id, width, highlights_key].freeze
      
      if @base_content_cache_key != cache_key
        @base_content_cache_key = cache_key

        lines = parsed_lines.flat_map do |line|
          begin
            result = case line
            when Gemini::LinkLine
              link_number += 1
              @links << line
              render_link(line, link_number)
            when Gemini::HeadingLine
              render_heading(line)
            when Gemini::PreformattedBlock
              render_preformatted(line)
            when Gemini::ListItemLine
              render_list_item(line)
            when Gemini::QuoteLine
              render_quote(line)
            when Gemini::TextLine
              render_text(line)
            else
              [line.text.to_s.encode('UTF-8', invalid: :replace, undef: :replace, replace: '').delete("\x00")]
            end
            @display_line += result.length
            result
          rescue => e
            [""]
          end
        end
        
        @base_content_cache = lines
      else
        @links.clear
        link_number = 0
        @display_line = 0
        
        parsed_lines.each do |line|
          case line
          when Gemini::LinkLine
            link_number += 1
            @links << line
          end
          height = case line
          when Gemini::PreformattedBlock
            [line.text.lines.count, 1].max
          else
            1
          end
          @display_line += height
        end
      end

      dl = 0
      out = @base_content_cache.map do |line|
        @display_line = dl
        dl += 1
        search_hl(line)
      end
      out.join("\n")
    end

    private

    def render_link(link, number)
      num_str = Styles::LINK_NUMBER.render("[#{number}]")

      style = if @highlighted_links.include?(number)
        Styles::LINK_HIGHLIGHTED
      elsif link.image?
        Styles::IMAGE_LINK
      elsif link.external?
        Styles::EXTERNAL_LINK
      else
        Styles::GEMINI_LINK
      end

      label = style.render(link.label)
      type_indicator = if link.image?
        " [IMG]"
      elsif link.external?
        " [EXT]"
      else
        ""
      end

      ["#{num_str} #{label}#{type_indicator}"]
    end

    def render_heading(line)
      style = Styles.heading(line.level)
      [style.render(line.text)]
    end

    def render_preformatted(block)
      highlighted = if block.alt_text && !block.alt_text.empty?
        highlight_code(block.text, block.alt_text)
      else
        block.text
      end
      
      safe_text = highlighted.to_s.force_encoding('BINARY').delete("\x00").force_encoding('UTF-8')
      [Styles::PREFORMATTED.render(safe_text)]
    end

    def highlight_code(code, language)
      return code if code.empty? || !ROUGE_AVAILABLE
      
      begin
        lexer = Rouge::Lexer.find_fancy(language) || Rouge::Lexer.find_fancy("plaintext")
        theme = Rouge::Themes::Monokai.new
        formatter = Rouge::Formatters::Terminal256.new(theme: theme)
        formatter.format(lexer.lex(code))
      rescue => e
        code
      end
    end

    def render_list_item(line)
      text = line.text.to_s.force_encoding('UTF-8')
      bullet = Styles::LIST_BULLET.render("  \u2022 ")
      ["#{bullet}#{Styles::LIST_TEXT.render(text)}"]
    end

    def render_quote(line)
      text = line.text.to_s.force_encoding('UTF-8')
      [Styles::QUOTE.render("\u2502 #{text}")]
    end

    def render_text(line)
      return [""] if line.text.strip.empty?
      [Styles::TEXT.render(line.text)]
    end

    def search_hl(text)
      return text unless @search
      @search.highlight(text, display_line: @display_line)
    end
  end
end
