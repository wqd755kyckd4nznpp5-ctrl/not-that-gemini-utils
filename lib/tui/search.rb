require_relative "ansi"

module TUI
  class Search
    attr_reader :term, :current_index

    HIGHLIGHT_ACTIVE = "\e[48;5;226;30m"
    HIGHLIGHT_INACTIVE = "\e[48;5;240;30m"

    Match = Struct.new(:display_line, :occurrence_on_line)

    def initialize
      @term = ""
      @matches = []
      @current_index = -1
      @highlight_cache = {}
    end

    def search(term, parsed_lines)
      @term = term
      @matches = []
      @current_index = -1
      @highlight_cache.clear

      return if term.empty?

      lower_term = term.downcase
      display_line = 0
      parsed_lines.each do |line|
        height = line_height(line)
        lower_text = line.text.downcase
        pos = 0
        nth = 0
        while (found = lower_text.index(lower_term, pos))
          @matches << Match.new(display_line, nth)
          pos = found + lower_term.length
          nth += 1
        end
        if line.is_a?(Gemini::LinkLine) && line.url.downcase.include?(lower_term) && nth == 0
          @matches << Match.new(display_line, -1)
        end
        display_line += height
      end

      @current_index = 0 unless @matches.empty?
    end

    def active?
      !@term.empty? && !@matches.empty?
    end

    def no_matches?
      !@term.empty? && @matches.empty?
    end

    def next_match
      return nil if @matches.empty?
      @current_index = (@current_index + 1) % @matches.length
      @matches[@current_index].display_line
    end

    def prev_match
      return nil if @matches.empty?
      @current_index = (@current_index - 1) % @matches.length
      @matches[@current_index].display_line
    end

    def current_line
      return nil if @matches.empty? || @current_index < 0
      @matches[@current_index].display_line
    end

    def match_count
      @matches.length
    end

    def position_label
      return "" unless active?
      "[#{@current_index + 1}/#{match_count}]"
    end

    def clear
      @term = ""
      @matches = []
      @current_index = -1
      @highlight_cache.clear
    end

    def matches_line?(parsed_line)
      return false if @term.empty?
      lower = @term.downcase
      return true if parsed_line.text.downcase.include?(lower)
      parsed_line.is_a?(Gemini::LinkLine) && parsed_line.url.downcase.include?(lower)
    end

    def highlight(styled_text, display_line: nil)
      return styled_text if @term.empty?

      cache_key = [styled_text.object_id, display_line].freeze
      return @highlight_cache[cache_key] if @highlight_cache.key?(cache_key)

      segments = TUI::Ansi.segments(styled_text)
      plain = segments.filter_map { |s| s[:char] }.join
      lower_plain = plain.downcase
      lower_term = @term.downcase

      occurrences = []
      pos = 0
      while (found = lower_plain.index(lower_term, pos))
        occurrences << found
        pos = found + lower_term.length
      end

      if occurrences.empty?
        @highlight_cache[cache_key] = styled_text
        return styled_text
      end

      active_nth = nil
      if display_line && @current_index >= 0
        current = @matches[@current_index]
        active_nth = current.occurrence_on_line if current.display_line == display_line
      end

      term_len = lower_term.length
      hl_ranges = occurrences.each_with_index.map do |offset, nth|
        hl = (nth == active_nth) ? 2 : 1
        [offset, offset + term_len, hl]
      end

      result = +""
      current_hl = 0
      ci = 0
      range_idx = 0
      segments.each do |seg|
        if seg[:escape]
          if current_hl > 0
            result << "\e[0m"
            result << seg[:escape]
            result << (current_hl == 2 ? HIGHLIGHT_ACTIVE : HIGHLIGHT_INACTIVE)
          else
            result << seg[:escape]
          end
        else
          while range_idx < hl_ranges.length && ci >= hl_ranges[range_idx][1]
            range_idx += 1
          end
          new_hl = if range_idx < hl_ranges.length
            r = hl_ranges[range_idx]
            ci >= r[0] ? r[2] : 0
          else
            0
          end
          if new_hl != current_hl
            result << "\e[0m" if current_hl > 0
            result << (new_hl == 2 ? HIGHLIGHT_ACTIVE : HIGHLIGHT_INACTIVE) if new_hl > 0
            current_hl = new_hl
          end
          result << seg[:char]
          ci += 1
        end
      end
      result << "\e[0m" if current_hl > 0
      
      @highlight_cache[cache_key] = result
      result
    end

    private

    def line_height(line)
      case line
      when Gemini::PreformattedBlock
        [line.text.lines.count, 1].max
      else
        1
      end
    end
  end
end
