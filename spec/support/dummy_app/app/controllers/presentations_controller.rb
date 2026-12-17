# Explicit renders and actions serving other formats than HTML.
class PresentationsController < ApplicationController
  # Explicit render, as a home page does.
  def home
    render 'presentations/show'
  end

  # Implicit render.
  def show; end

  def html_only
    respond_to do |format|
      format.html { render :show }
    end
  end

  # Reads the body itself, whatever its Content-Type claims.
  def webhook
    render plain: request.raw_post
  end

  def data
    respond_to do |format|
      format.html { render :show }
      format.json { render json: { name: 'mark-don' } }
    end
  end
end
