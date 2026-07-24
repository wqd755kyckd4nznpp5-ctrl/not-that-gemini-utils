module TUI
  class LinkNavigator
    attr_reader :links, :prefix, :highlighted_indices

    def initialize
      @links = []
      @prefix = ""
      @highlighted_indices = []
    end

    def set_links(links)
      @links = links
      @prefix = ""
      @highlighted_indices = []
    end

    def active?
      !@prefix.empty?
    end

    def append_digit(digit)
      new_prefix = @prefix + digit.to_s
      matching = matching_indices(new_prefix)

      return :no_match if matching.empty?

      if matching.length == 1 && matching.first.to_s == new_prefix
        link_index = matching.first
        reset
        return [:navigate, link_index]
      end

      @prefix = new_prefix
      @highlighted_indices = matching
      :filtering
    end

    def reset
      @prefix = ""
      @highlighted_indices = []
    end

    def highlighted?(link_number)
      @highlighted_indices.include?(link_number)
    end

    private

    def matching_indices(prefix)
      @links.each_index
        .select { |i| (i + 1).to_s.start_with?(prefix) }
        .map { |i| i + 1 }
    end
  end
end
