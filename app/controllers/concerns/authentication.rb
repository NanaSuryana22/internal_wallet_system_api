module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :authenticate_user!
  end

  private

  def authenticate_user!
    @current_user = User.find_by(id: session[:user_id])

    return if @current_user

    reset_session if session[:user_id].present?
    render_api_error(
      code: "unauthorized",
      message: "Authentication required.",
      status: :unauthorized
    )
  end

  attr_reader :current_user
end
