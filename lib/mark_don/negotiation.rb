module MarkDon
  # Reads the q-values of an Accept header. Rails sorts the types then drops their
  # q-values, so Markdown and HTML cannot be compared from request.formats.
  class Negotiation
    HTML     = 'text/html'.freeze
    MARKDOWN = 'text/markdown'.freeze

    def initialize(accept)
      @ranges = parse(accept)
    end

    # Markdown must be acceptable and preferred to HTML. On a tie, the client has
    # to have named it: a wildcard alone gets HTML.
    def markdown?
      markdown = quality(MARKDOWN)
      html     = quality(HTML)

      markdown.positive? && (markdown > html || (markdown == html && @ranges.key?(MARKDOWN)))
    end

    def html?
      quality(HTML).positive?
    end

    # The q-value of the most precise range matching the type, 0 when none does.
    def quality(type)
      @ranges[type] || @ranges["#{type.split('/').first}/*"] || @ranges['*/*'] || 0.0
    end

    private

    # Never raises: the header comes from the client.
    def parse(accept)
      accept.to_s.b.downcase.split(',').each_with_object({}) do |entry, ranges|
        type, *params = entry.split(';').map(&:strip)
        next if type.nil? || type.empty?

        ranges[type] = [q_value(params), ranges.fetch(type, 0.0)].max
      end
    end

    # A missing or unreadable q counts as 1.
    def q_value(params)
      q = params.filter_map { |param| param[/\Aq\s*=\s*(\d+(?:\.\d*)?|\.\d+)\z/, 1] }.first

      q ? q.to_f.clamp(0.0, 1.0) : 1.0
    end
  end
end
