# Uses per-action format.markdown — the standard usage pattern.
class RoomsController < ApplicationController
  def show
    respond_to do |format|
      format.html
      format.markdown
    end
  end

  def photo
    send_data "\x89PNG\r\n".b, type: 'image/png', disposition: :inline
  end
end
