module MarkDon
  module ControllerHelpers
    extend ActiveSupport::Concern

    included do
      extend ClassMethods
    end

    module ClassMethods
      # Declares that this controller supports markdown responses.
      # With no arguments, this is a semantic label only — the global around_action
      # already handles all markdown requests.
      # Pass `only:` or `except:` to restrict markdown conversion to specific actions.
      def markdown_render(only: nil, except: nil)
        return unless only || except

        skip_around_action :mark_don_handle_markdown_request
        around_action :mark_don_handle_markdown_request, only: only, except: except
      end
    end
  end
end
