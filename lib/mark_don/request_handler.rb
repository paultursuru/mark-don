require 'mark_don/negotiation'

module MarkDon
  MARKDOWN_FORMAT_SYMBOLS = %i[markdown md].freeze

  module RequestHandler
    # An explicit `render` must not fail with a 500 when no template matches what
    # was asked for (`Accept: image/png`, `/page.json`): fall back to the HTML one.
    # respond_to and implicit renders don't come through here and keep their 406.
    def render(*args, &block)
      mark_don_fall_back_to_html_templates
      super
    end

    def mark_don_handle_markdown_request(&action)
      markdown_requested = mark_don_negotiate_format

      action.call

      # Only HTML pages have a Markdown representation: files, JSON, etc. are left untouched.
      return unless performed? && response.media_type == 'text/html'

      mark_don_vary_on_accept
      return unless markdown_requested && response.successful?

      self.response_body    = MarkDon::Converter.convert(Array(response_body).join)
      response.content_type = 'text/markdown'
    end

    private

    # Returns whether an HTML response must be converted, and makes Rails render
    # HTML where it would have looked for Markdown.
    def mark_don_negotiate_format
      if mark_don_explicit_format?
        markdown = mark_don_markdown?(request.format) || request.path.end_with?('.md', '.markdown')
        request.format = :html if markdown
        mark_don_fall_back_to_html_for_text
        return markdown
      end
      return false if request.class.ignore_accept_header

      negotiation = MarkDon::Negotiation.new(request.get_header('HTTP_ACCEPT'))
      markdown    = negotiation.markdown?
      mark_don_rewrite_formats(negotiation, markdown)
      markdown
    end

    # Rewrites the formats chosen by Rails without discarding the other ones, so
    # that actions serving JSON, files, etc. still find theirs.
    def mark_don_rewrite_formats(negotiation, markdown)
      chosen = request.formats
      formats =
        if markdown
          # HTML takes Markdown's place. Added last when Rails ignored the header.
          chosen.map { |format| mark_don_markdown?(format) ? Mime[:html] : format } | [Mime[:html]]
        else
          others = chosen.reject { |format| mark_don_markdown?(format) }
          fallback = negotiation.html? || (others.empty? && chosen.any?)
          fallback ? others | [Mime[:html]] : others
        end

      # request.formats= would overwrite params[:format].
      request.set_header('action_dispatch.request.formats', formats) unless formats == chosen
    end

    # `.txt` URLs get HTML rather than a 406. A text template or `format.text`
    # still wins, as :text stays first.
    def mark_don_fall_back_to_html_for_text
      return unless request.format.to_sym == :text

      request.set_header('action_dispatch.request.formats', request.formats | [Mime[:html]])
    end

    def mark_don_fall_back_to_html_templates
      return unless respond_to?(:lookup_context)
      return if lookup_context.formats.include?(:html)

      lookup_context.formats = lookup_context.formats + [:html]
    end

    # A format set by the URL wins over the Accept header.
    def mark_don_explicit_format?
      request.path.end_with?('.md', '.markdown') || mark_don_format_param?
    end

    # An unreadable body must not fail here: the action may not need the params.
    def mark_don_format_param?
      request.parameters[:format].present?
    rescue ActionController::BadRequest, ActionDispatch::Http::Parameters::ParseError
      false
    end

    def mark_don_markdown?(format)
      MarkDon::MARKDOWN_FORMAT_SYMBOLS.include?(format&.to_sym)
    end

    # Caches must not serve one representation to a client asking for the other.
    def mark_don_vary_on_accept
      vary = response.headers['Vary'].to_s.split(',').map(&:strip)
      response.headers['Vary'] = [*vary, 'Accept'].join(', ') unless vary.include?('Accept')
    end
  end
end
