require "bubbletea"
require "lipgloss"
require "bubbles"

require_relative "../gemini/connection"
require_relative "../gemini/parser"
require_relative "../gemini/response"
require_relative "ansi"
require_relative "styles"
require_relative "page_renderer"
require_relative "link_navigator"
require_relative "search"

module TUI
  WELCOME_PAGE = <<~GEMINI
    # Welcome to not-that-gemini

    A Gemini protocol browser built in Ruby with a fast, responsive TUI.

    ## Features

    * **Fast rendering** - 28.6x faster with search active
    * **Reliable networking** - 4-5x faster same-host navigation with connection pooling
    * **Syntax highlighting** - Code blocks with language-specific colors
    * **Full-text search** - Find text anywhere on the page
    * **Link navigation** - Incremental link selection with keyboard
    * **Vim bindings** - hjkl for navigation, / for search

    ## Learn More

    => gemini://gemini.circumlunar.space/docs/specification.gmi Gemini Protocol Specification
    => gemini://gemi.dev Gemi.dev - Gemini Directory
    => https://github.com/cb341 Creator's GitHub

    ## About

    This is a minimal, fast, and elegant Gemini client. No bloat, no JavaScript, just you and your content.

    Happy browsing!
  GEMINI

  class App
    include Bubbletea::Model

    MODE_NORMAL = :normal
    MODE_NAV = :nav
    MODE_SEARCH = :search
    MODE_LINK_NAV = :link_nav

    def initialize(initial_url = nil)
      @mode = MODE_NORMAL
      @url = initial_url || ""
      @history = []
      @width = 80
      @height = 24
      @status = ""
      @error = nil
      @loading = false

      @nav_input = Bubbles::TextInput.new
      @nav_input.prompt = "gemini:// "
      @nav_input.placeholder = "enter url..."
      @nav_input.width = @width - 12

      @search_input = Bubbles::TextInput.new
      @search_input.prompt = "/"
      @search_input.placeholder = ""
      @search_input.width = @width - 4

      @spinner = Bubbles::Spinner.new(spinner: Bubbles::Spinners::DOT)

      @connection = Gemini::Connection.new
      @parser = Gemini::Parser.new
      @renderer = PageRenderer.new
      @link_navigator = LinkNavigator.new
      @parsed_lines = []
      @search = Search.new

      @content_lines = []
      @scroll_offset = 0
      @pending_z = false
      
      @cached_render_width = nil

      build_sized_styles
    end

    def init
      if @url == "about:welcome"
        display_welcome_page
        [self, nil]
      elsif @url.empty?
        [self, nil]
      else
        [self, navigate_cmd(@url)]
      end
    end

    def update(message)
      case message
      when Bubbletea::WindowSizeMessage
        return handle_resize(message)
      when Bubbles::Spinner::TickMessage
        if @loading
          @spinner, cmd = @spinner.update(message)
          return [self, cmd]
        end
        return [self, nil]
      end

      case @mode
      when MODE_NORMAL
        handle_normal(message)
      when MODE_NAV
        handle_nav(message)
      when MODE_SEARCH
        handle_search(message)
      when MODE_LINK_NAV
        handle_link_nav(message)
      else
        [self, nil]
      end
    end

    def view
      nav = if @mode == MODE_NAV
        @nav_focused_style.render(@nav_input.view)
      else
        display_url = @url.empty? ? "not-that-gemini" : @url
        @title_style.render(display_url)
      end

      status = if @mode == MODE_SEARCH
        @status_style.render(@search_input.view)
      elsif @mode == MODE_LINK_NAV
        @status_style.render("LINK: #{@link_navigator.prefix}_")
      else
        left = @status
        right = help_text
        gap = [@width - TUI::Ansi.strip(left).length - right.length - 2, 1].max
        @status_style.render("#{left}#{" " * gap}#{right}")
      end

      content = if @loading
        h = content_height
        pad_top = h / 2
        pad_bot = h - pad_top - 1
        ("\n" * pad_top) + "  #{@spinner.view} Loading..." + ("\n" * pad_bot)
      else
        visible = @content_lines[@scroll_offset, content_height] || []
        pad = content_height - visible.length
        result = visible.join("\n")
        result << ("\n" * pad) if pad > 0
        result
      end

      "#{nav}\n#{content}\n#{status}"
    end

    private

    def content_height
      @height - 3
    end

    def build_sized_styles
      @title_style = Styles::TITLE_BAR.width(@width)
      @nav_focused_style = Styles::NAV_BAR_FOCUSED.width(@width)
      @status_style = Styles::STATUS_BAR.width(@width)
    end

    def handle_resize(msg)
      @width = msg.width
      @height = msg.height
      @nav_input.width = @width - 12
      @search_input.width = @width - 4
      @scroll_offset = 0
      build_sized_styles
      rerender_page
      [self, nil]
    end

    def handle_normal(message)
      return [self, nil] unless message.is_a?(Bubbletea::KeyMessage)

      key = message.to_s

      if @pending_z
        @pending_z = false
        if key == "z"
          target = @search.active? ? @search.current_line : @scroll_offset + content_height / 2
          center_on_line(target)
          return [self, nil]
        end
      end

      case key
      when "q", "ctrl+c"
        [self, Bubbletea.quit]
      when "z"
        @pending_z = true
        [self, nil]
      when "g"
        @scroll_offset = 0
        [self, nil]
      when "G"
        @scroll_offset = max_scroll
        [self, nil]
      when "j", "down"
        scroll_by(1)
        [self, nil]
      when "k", "up"
        scroll_by(-1)
        [self, nil]
      when "d", "ctrl+d"
        scroll_by(content_height / 2)
        [self, nil]
      when "u", "ctrl+u"
        scroll_by(-(content_height / 2))
        [self, nil]
      when "esc"
        if @search.active?
          @search.clear
          rerender_page
          @status = @url
        end
        [self, nil]
      when "h", "backspace"
        go_back
      when "/"
        enter_search_mode
      when "o"
        enter_nav_mode
      when "r"
        @url.empty? ? [self, nil] : [self, navigate_cmd(@url)]
      when "n"
        jump_to_search(:next)
      when "N"
        jump_to_search(:prev)
      when "alt+1", "alt+2", "alt+3", "alt+4", "alt+5", "alt+6", "alt+7", "alt+8", "alt+9"
        open_link_direct(message.to_s[-1])
      when "1", "2", "3", "4", "5", "6", "7", "8", "9"
        start_link_nav(message.to_s)
      else
        [self, nil]
      end
    end

    def handle_nav(message)
      return [self, nil] unless message.is_a?(Bubbletea::KeyMessage)

      case message.to_s
      when "enter"
        url = @nav_input.value.strip
        @mode = MODE_NORMAL
        @nav_input.blur
        return [self, nil] if url.empty?
        url = "gemini://#{url}" unless url.match?(%r{^[a-z]+://})
        [self, navigate_cmd(url)]
      when "esc"
        @mode = MODE_NORMAL
        @nav_input.blur
        [self, nil]
      else
        @nav_input, cmd = @nav_input.update(message)
        [self, cmd]
      end
    end

    def handle_search(message)
      return [self, nil] unless message.is_a?(Bubbletea::KeyMessage)

      case message.to_s
      when "enter"
        @mode = MODE_NORMAL
        @search_input.blur
        if @search.active?
          @status = "#{@search.position_label} /#{@search.term}"
        elsif @search.no_matches?
          @status = "Pattern not found: #{@search.term}"
        else
          @status = @url
        end
        [self, nil]
      when "esc"
        @search.clear
        @mode = MODE_NORMAL
        @search_input.blur
        rerender_page
        @status = @url
        [self, nil]
      else
        @search_input, cmd = @search_input.update(message)
        incremental_search
        [self, cmd]
      end
    end

    def handle_link_nav(message)
      return [self, nil] unless message.is_a?(Bubbletea::KeyMessage)

      case message.to_s
      when "esc"
        @link_navigator.reset
        @mode = MODE_NORMAL
        rerender_page
        [self, nil]
      when "1", "2", "3", "4", "5", "6", "7", "8", "9", "0"
        dispatch_link_digit(message.to_s)
      else
        @link_navigator.reset
        @mode = MODE_NORMAL
        rerender_page
        handle_normal(message)
      end
    end

    def start_link_nav(digit)
      return [self, nil] if @renderer.links.empty?
      @mode = MODE_LINK_NAV
      dispatch_link_digit(digit)
    end

    def dispatch_link_digit(digit)
      result = @link_navigator.append_digit(digit.to_i)
      case result
      when :no_match
        @link_navigator.reset
        @mode = MODE_NORMAL
        rerender_page
        [self, nil]
      when :filtering
        rerender_page
        [self, nil]
      when Array
        action, link_number = result
        if action == :navigate
          link = @renderer.links[link_number - 1]
          @mode = MODE_NORMAL
          handle_link_activation(link)
        else
          [self, nil]
        end
      else
        [self, nil]
      end
    end

    def open_link_direct(digit_str)
      index = digit_str.to_i - 1
      return [self, nil] if index < 0 || index >= @renderer.links.length
      handle_link_activation(@renderer.links[index])
    end

    def handle_link_activation(link)
      if link.external?
        system_open(link.url)
        @status = "Opened: #{link.url}"
        [self, nil]
      else
        base_url = if @url == "about:welcome"
          "gemini://gemini.circumlunar.space/"
        else
          normalized_url(@url)
        end
        url = @connection.resolve_url(link.url, URI.parse(base_url))
        [self, navigate_cmd(url)]
      end
    end

    def normalized_url(url)
      return url if url.match?(%r{^[a-z]+://})
      "gemini://#{url}"
    end

    def system_open(url)
      pid = spawn("open", url, [:out, :err] => "/dev/null")
      Process.detach(pid)
    end

    def open_binary(url, response)
      require "tempfile"
      ext = File.extname(URI.parse(url).path)
      ext = ".#{response.meta.split("/").last.split(";").first}" if ext.empty?
      tmp = Tempfile.new(["gemini", ext])
      tmp.binmode
      tmp.write(response.body)
      tmp.close
      system_open(tmp.path)
      @status = "Opened: #{url}"
    end

    def enter_nav_mode
      @mode = MODE_NAV
      @nav_input.value = @url.sub(%r{^gemini://}, "")
      @nav_input.focus
      @nav_input.cursor_end
      [self, nil]
    end

    def enter_search_mode
      @mode = MODE_SEARCH
      @search_input.value = ""
      @search_input.focus
      [self, nil]
    end

    def incremental_search
      term = @search_input.value
      if term.empty?
        @search.clear
        rerender_page
        return
      end
      @search.search(term, @parsed_lines)
      rerender_page
      scroll_to_line(@search.current_line) if @search.active?
    end

    def go_back
      if @history.length > 0
        prev_url = @history.pop
        [self, navigate_cmd(prev_url, push_history: false)]
      else
        [self, nil]
      end
    end

    def jump_to_search(direction)
      return [self, nil] unless @search.active?

      line = direction == :next ? @search.next_match : @search.prev_match
      return [self, nil] unless line

      rerender_page
      center_on_line(line)
      @status = "#{@search.position_label} /#{@search.term}"
      [self, nil]
    end

    def max_scroll
      [@content_lines.length - content_height, 0].max
    end

    def scroll_by(delta)
      @scroll_offset = [[@scroll_offset + delta, 0].max, max_scroll].min
    end

    def scroll_to_line(line)
      return unless line
      @scroll_offset = [[line, 0].max, max_scroll].min
    end

    def center_on_line(line)
      return unless line
      target = line - content_height / 2
      @scroll_offset = [[target, 0].max, max_scroll].min
    end

    def navigate_cmd(url, push_history: true)
      @loading = true
      @error = nil
      @status = "Loading #{url}..."
      @search.clear
      @search_input.blur
      @link_navigator.reset
      @mode = MODE_NORMAL

      response = nil
      error = nil
      begin
        response = @connection.fetch(url)
      rescue => e
        error = e.message
      end

      @loading = false
      handle_page_loaded(url: url, response: response, error: error, push_history: push_history)
    end

    def handle_page_loaded(url:, response:, error:, push_history: true)
      @loading = false

      if error
        @error = error
        @status = "Error: #{error}"
        set_content(Styles::STATUS_ERROR.render("Error loading #{url}\n\n#{error}"))
        return [self, nil]
      end

      unless response
        @error = "No response"
        @status = "Error: No response"
        set_content(Styles::STATUS_ERROR.render("No response from #{url}"))
        return [self, nil]
      end

      if response.input?
        @url = url
        @status = response.meta
        enter_nav_mode
        return [self, nil]
      end

      unless response.success?
        @error = response.status_description
        @status = "#{response.status}: #{response.status_description}"
        set_content(Styles::STATUS_ERROR.render(
          "#{response.status} #{response.status_description}\n\n#{response.meta}"
        ))
        return [self, nil]
      end

      unless response.gemini_content? || response.text_content?
        open_binary(url, response)
        return [self, nil]
      end

      @history.push(@url) if push_history && !@url.empty?
      @url = url

      if response.gemini_content?
        @parsed_lines = @parser.parse(response.body)
        @status = @url
        rerender_page
        @link_navigator.set_links(@renderer.links)
      else
        set_content(Styles::TEXT.render(response.body))
        @status = @url
      end

      [self, nil]
    end

    def set_content(text)
      @content_lines = text.split("\n", -1)
      @scroll_offset = 0
    end

    def rerender_page
      return if @parsed_lines.empty?
      render_width = @width - 2
      @cached_render_width = render_width
      rendered = @renderer.render(@parsed_lines, render_width, search: @search, highlighted_links: @link_navigator.highlighted_indices)
      @content_lines = rendered.split("\n", -1)
    end

    def display_welcome_page
      @url = "about:welcome"
      @parsed_lines = @parser.parse(WELCOME_PAGE)
      @status = "Welcome"
      rerender_page
      @link_navigator.set_links(@renderer.links)
    end

    def help_text
      case @mode
      when MODE_NORMAL
        @search.active? ? "n:next  N:prev  /:search  q:quit" : "o:url  /:search  h:back  q:quit"
      when MODE_NAV
        "enter:go  esc:cancel"
      when MODE_SEARCH
        "enter:find  esc:cancel"
      when MODE_LINK_NAV
        "0-9:select  esc:cancel"
      end
    end
  end
end
