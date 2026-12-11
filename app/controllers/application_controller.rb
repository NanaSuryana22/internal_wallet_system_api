class ApplicationController < ActionController::API
  private

  def render_api_error(code:, message:, status:, details: nil)
    error = { code: code, message: message }
    error[:details] = details if details
    render json: { error: error }, status: status
  end

  def decimal_string(value)
    whole, fractional = value.round(2).to_s("F").split(".", 2)
    "#{whole}.#{fractional.to_s.ljust(2, "0")}"
  end
end
