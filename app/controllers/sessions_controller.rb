class SessionsController < ApplicationController
  def create
    email = params[:email].to_s.strip.downcase
    user = User.find_by(email: email)

    if user&.authenticate(params[:password].to_s)
      reset_session
      session[:user_id] = user.id

      render json: {
        message: "Login successful",
        user: {
          id: user.id,
          name: user.name,
          email: user.email
        }
      }, status: :ok
    else
      render_api_error(
        code: "invalid_credentials",
        message: "Invalid email or password.",
        status: :unauthorized
      )
    end
  end

  def destroy
    reset_session

    render json: { message: "Logged out successfully." }, status: :ok
  end
end
