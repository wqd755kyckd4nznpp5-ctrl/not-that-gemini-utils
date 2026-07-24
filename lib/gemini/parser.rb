module Gemini
  class Line
    attr_reader :type, :text

    def initialize(type, text)
      @type = type
      @text = text
    end
  end

  class LinkLine < Line
    LINK_REGEX = /^=>\s*(\S+)(?:\s+(.*))?$/.freeze
    URL_SCHEME_REGEX = /^[a-z]+:\/\//.freeze
    IMAGE_REGEX = /\.(png|jpg|jpeg|gif|bmp|svg|webp)$/i.freeze

    attr_reader :url, :label

    def initialize(url, label)
      @url = url
      @label = label || url
      super(:link, @label)
    end

    def gemini?
      url.start_with?("gemini://") || !url.match?(URL_SCHEME_REGEX)
    end

    def external?
      !gemini? && url.match?(URL_SCHEME_REGEX)
    end

    def image?
      url.match?(IMAGE_REGEX)
    end
  end

  class HeadingLine < Line
    attr_reader :level

    def initialize(level, text)
      @level = level
      super(:heading, text)
    end
  end

  class PreformattedBlock < Line
    PREFORMATTED_START = "```".freeze

    attr_reader :alt_text

    def initialize(text, alt_text)
      @alt_text = alt_text
      super(:preformatted, text)
    end
  end

  class ListItemLine < Line
    def initialize(text)
      super(:list_item, text)
    end
  end

  class QuoteLine < Line
    def initialize(text)
      super(:quote, text)
    end
  end

  class TextLine < Line
    def initialize(text)
      super(:text, text)
    end
  end

  class Parser
    HEADING_3_REGEX = /^###\s+(.*)/.freeze
    HEADING_2_REGEX = /^##\s+(.*)/.freeze
    HEADING_1_REGEX = /^#\s+(.*)/.freeze
    LIST_REGEX = /^\*\s+(.*)/.freeze
    QUOTE_REGEX = /^>(.*)/.freeze

    def parse(raw)
      lines = []
      in_preformatted = false
      pre_lines = []
      pre_alt = ""

      raw.each_line do |line|
        line = line.chomp

        if line.start_with?(PreformattedBlock::PREFORMATTED_START)
          if in_preformatted
            lines << PreformattedBlock.new(pre_lines.join("\n"), pre_alt)
            pre_lines = []
            pre_alt = ""
          else
            pre_alt = line[3..].strip
          end
          in_preformatted = !in_preformatted
          next
        end

        if in_preformatted
          pre_lines << line
          next
        end

        lines << parse_line(line)
      end

      lines << PreformattedBlock.new(pre_lines.join("\n"), pre_alt) if in_preformatted
      lines
    end

    private

    def parse_line(line)
      case line
      when LinkLine::LINK_REGEX
        LinkLine.new($1, $2&.strip)
      when HEADING_3_REGEX
        HeadingLine.new(3, $1)
      when HEADING_2_REGEX
        HeadingLine.new(2, $1)
      when HEADING_1_REGEX
        HeadingLine.new(1, $1)
      when LIST_REGEX
        ListItemLine.new($1)
      when QUOTE_REGEX
        QuoteLine.new($1.strip)
      else
        TextLine.new(line)
      end
    end
  end
end
