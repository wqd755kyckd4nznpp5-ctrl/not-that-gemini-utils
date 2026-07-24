require "lipgloss"

module TUI
  module Styles
    HEADING_1       = Lipgloss::Style.new.bold(true).foreground("#FF6B6B").margin_bottom(1)
    HEADING_2       = Lipgloss::Style.new.bold(true).foreground("#FFD93D")
    HEADING_3       = Lipgloss::Style.new.bold(true).foreground("#6BCB77")
    LINK_NUMBER     = Lipgloss::Style.new.foreground("#6C9BCF").bold(true)
    GEMINI_LINK     = Lipgloss::Style.new.foreground("#C9B1FF").underline(true)
    EXTERNAL_LINK   = Lipgloss::Style.new.foreground("#FF9B50").underline(true)
    IMAGE_LINK      = Lipgloss::Style.new.foreground("#95E1D3").italic(true)
    LINK_HIGHLIGHTED = Lipgloss::Style.new.background("#3D3D5C").bold(true)
    PREFORMATTED    = Lipgloss::Style.new.foreground("#B8B8B8")
    QUOTE           = Lipgloss::Style.new.foreground("#A8A8A8").italic(true)
    LIST_BULLET     = Lipgloss::Style.new.foreground("#FF6B6B")
    LIST_TEXT       = Lipgloss::Style.new.foreground("#E8E8E8")
    TEXT            = Lipgloss::Style.new.foreground("#D4D4D4")
    NAV_BAR         = Lipgloss::Style.new.foreground("#E8E8E8").background("#2D2D3F").padding_left(1).padding_right(1)
    NAV_BAR_FOCUSED = Lipgloss::Style.new.foreground("#FFFFFF").background("#4A4A6A").padding_left(1).padding_right(1)
    STATUS_BAR      = Lipgloss::Style.new.foreground("#A8A8A8").background("#1E1E2E").padding_left(1).padding_right(1)
    STATUS_ERROR    = Lipgloss::Style.new.foreground("#FF6B6B").background("#1E1E2E").padding_left(1).padding_right(1)
    TITLE_BAR       = Lipgloss::Style.new.foreground("#C9B1FF").background("#2D2D3F").bold(true).padding_left(1).padding_right(1)
    SEARCH_MATCH    = Lipgloss::Style.new.background("#4A4A2A").foreground("#FFD93D")

    HEADINGS = { 1 => HEADING_1, 2 => HEADING_2, 3 => HEADING_3 }.freeze

    def self.heading(level)
      HEADINGS[level]
    end
  end
end
