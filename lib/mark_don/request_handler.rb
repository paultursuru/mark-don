module MarkDon
  MARKDOWN_FORMAT_SYMBOLS = %i[markdown md].freeze

  module RequestHandler
    def mark_don_handle_markdown_request(&action)
      markdown_requested = MarkDon::MARKDOWN_FORMAT_SYMBOLS.include?(request.format.symbol)
      request.format = :html if markdown_requested

      action.call

      # Only HTML pages have a Markdown representation: files, JSON, etc. are left untouched.
      return unless performed? && response.media_type == 'text/html'

      mark_don_vary_on_accept
      return unless markdown_requested && response.successful?

      self.response_body    = MarkDon::Converter.convert(Array(response_body).join)
      response.content_type = 'text/markdown'
    end

    private

    # Caches must not serve one representation to a client asking for the other.
    def mark_don_vary_on_accept
      vary = response.headers['Vary'].to_s.split(',').map(&:strip)
      response.headers['Vary'] = [*vary, 'Accept'].join(', ') unless vary.include?('Accept')
    end
  end
end
