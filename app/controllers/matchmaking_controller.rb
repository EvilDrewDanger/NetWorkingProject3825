class MatchmakingController < ApplicationController
  before_action :require_user

  def index
  end

  private

  def require_user
    redirect_to login_path, notice: "Please log in to find a match." unless current_user
  end
end
