module TUI
  module Ansi
    SGR_PATTERN = /\e\[[0-9;]*m/

    def self.strip(str)
      str.gsub(SGR_PATTERN, "")
    end

    SEGMENT_PATTERN = /(\e\[[0-9;]*m)|(.)/m

    def self.segments(str)
      str.scan(SEGMENT_PATTERN).map do |esc, ch|
        esc ? { escape: esc } : { char: ch }
      end
    end
  end
end
