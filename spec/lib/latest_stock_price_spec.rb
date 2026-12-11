require "rails_helper"
require "latest_stock_price"

RSpec.describe LatestStockPrice do
  let(:environment) do
    {
      "RAPIDAPI_KEY" => "test-key",
      "RAPIDAPI_HOST" => "test-host",
      "RAPIDAPI_BASE_URL" => "https://rapidapi.example.test/",
      "RAPIDAPI_PRICE_PATH" => "TODO/single",
      "RAPIDAPI_PRICE_SYMBOL_PARAM" => "ticker",
      "RAPIDAPI_PRICES_PATH" => "TODO/multiple",
      "RAPIDAPI_PRICES_SYMBOLS_PARAM" => "tickers",
      "RAPIDAPI_PRICES_SEPARATOR" => "|",
      "RAPIDAPI_PRICE_ALL_PATH" => "TODO/all"
    }
  end
  let(:configuration) { LatestStockPrice::Configuration.new(environment) }
  let(:client) { LatestStockPrice::Client.new(configuration: configuration) }
  let(:http) { instance_double(Net::HTTP) }

  def stub_http_response(status:, body:)
    response_class = Net::HTTPResponse::CODE_TO_OBJ.fetch(status.to_s)
    response = response_class.new("1.1", status.to_s, "test")
    allow(response).to receive(:body).and_return(body)
    allow(Net::HTTP).to receive(:start).and_yield(http)
    allow(http).to receive(:request).and_return(response)
    response
  end

  it "uses provider-configured route, parameter, and RapidAPI headers for a price" do
    stub_http_response(status: 200, body: '{"price":12.5}')
    expect(http).to receive(:request) do |request|
      expect(request.path).to eq("/TODO/single?ticker=ACME")
      expect(request["X-RapidAPI-Key"]).to eq("test-key")
      expect(request["X-RapidAPI-Host"]).to eq("test-host")
    end.and_return(Net::HTTPOK.new("1.1", "200", "OK").tap do |response|
      allow(response).to receive(:body).and_return('{"price":12.5}')
    end)

    expect(client.price("ACME")).to eq("price" => 12.5)
  end

  it "uses configured multi-symbol parameter formatting" do
    stub_http_response(status: 200, body: "[]")
    expect(http).to receive(:request) do |request|
      expect(request.path).to eq("/TODO/multiple?tickers=A%7CB")
    end.and_return(Net::HTTPOK.new("1.1", "200", "OK").tap do |response|
      allow(response).to receive(:body).and_return("[]")
    end)

    expect(client.prices(%w[A B])).to eq([])
  end

  it "uses the configured all-prices route" do
    stub_http_response(status: 200, body: "[]")
    expect(http).to receive(:request) do |request|
      expect(request.path).to eq("/TODO/all")
    end.and_return(Net::HTTPOK.new("1.1", "200", "OK").tap do |response|
      allow(response).to receive(:body).and_return("[]")
    end)

    expect(client.price_all).to eq([])
  end

  it "maps authentication and malformed JSON responses to library errors" do
    stub_http_response(status: 401, body: "")
    expect { client.price("ACME") }.to raise_error(LatestStockPrice::Errors::AuthenticationError)

    stub_http_response(status: 200, body: "{")
    expect { client.price("ACME") }.to raise_error(LatestStockPrice::Errors::ResponseError)
  end

  it "maps network failures to a request error" do
    allow(Net::HTTP).to receive(:start).and_raise(SocketError, "host unavailable")

    expect {
      client.price("ACME")
    }.to raise_error(LatestStockPrice::Errors::RequestError, /host unavailable/)
  end

  it "requires provider-defined endpoint and parameter configuration" do
    incomplete = LatestStockPrice::Configuration.new(
      "RAPIDAPI_KEY" => "test-key",
      "RAPIDAPI_HOST" => "test-host",
      "RAPIDAPI_BASE_URL" => "https://rapidapi.example.test/"
    )

    expect {
      LatestStockPrice::Client.new(configuration: incomplete).price("ACME")
    }.to raise_error(LatestStockPrice::Errors::ConfigurationError, /TODO/)
  end

  it "rejects non-HTTPS base URLs and absolute endpoint URLs" do
    expect {
      LatestStockPrice::Configuration.new(environment.merge("RAPIDAPI_BASE_URL" => "http://example.test/"))
    }.to raise_error(LatestStockPrice::Errors::ConfigurationError, /HTTPS/)

    configuration_with_external_path = LatestStockPrice::Configuration.new(
      environment.merge("RAPIDAPI_PRICE_PATH" => "https://other.example.test/steal-key")
    )

    expect {
      LatestStockPrice::Client.new(configuration: configuration_with_external_path).price("ACME")
    }.to raise_error(LatestStockPrice::Errors::ConfigurationError, /relative path/)
  end

  it "exposes all public methods through the facade" do
    facade_client = instance_double(LatestStockPrice::Client)
    allow(described_class).to receive(:client).and_return(facade_client)
    allow(facade_client).to receive(:price).with("ACME").and_return(:price)
    allow(facade_client).to receive(:prices).with(%w[A B]).and_return(:prices)
    allow(facade_client).to receive(:price_all).and_return(:all)

    expect(described_class.price("ACME")).to eq(:price)
    expect(described_class.prices(%w[A B])).to eq(:prices)
    expect(described_class.price_all).to eq(:all)
  end
end
