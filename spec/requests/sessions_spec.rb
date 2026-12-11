require 'rails_helper'

RSpec.describe "Sessions", type: :request do
  let!(:user) do
    User.create!(
      name: "Session User",
      email: "session@example.com",
      password: "password123"
    )
  end

  it "creates a session for valid credentials and clears it on logout" do
    post "/login", params: { email: "SESSION@example.com", password: "password123" }, as: :json

    expect(response).to have_http_status(:ok)
    expect(JSON.parse(response.body).dig("user", "id")).to eq(user.id)
    expect(response.headers["Set-Cookie"]).to include("_internal_wallet_system_session")

    get "/api/wallet"
    expect(response).to have_http_status(:ok)

    delete "/logout"
    expect(response).to have_http_status(:ok)

    get "/api/wallet"
    expect(response).to have_http_status(:unauthorized)
    expect(JSON.parse(response.body).dig("error", "code")).to eq("unauthorized")
  end

  it "does not create a session for invalid credentials" do
    post "/login", params: { email: user.email, password: "incorrect" }, as: :json

    expect(response).to have_http_status(:unauthorized)
    expect(JSON.parse(response.body).dig("error", "code")).to eq("invalid_credentials")
  end
end
