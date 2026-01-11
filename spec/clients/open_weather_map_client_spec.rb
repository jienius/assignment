require 'rails_helper'

RSpec.describe OpenWeatherMapClient do
  let(:api_key) { 'test_api_key' }
  let(:base_url) { 'https://api.openweathermap.org/data/2.5' }
  let(:client) { OpenWeatherMapClient.new(api_key: api_key, base_url: base_url) }
  
  let(:sample_forecast_response) do
    {
      'list' => [
        {
          'dt' => Time.parse('2024-01-10 12:00:00').to_i,
          'main' => { 'temp' => 42.5 },
          'weather' => [{ 'description' => 'light rain', 'icon' => '10n' }]
        }
      ]
    }
  end
  
  let(:sample_current_weather_response) do
    {
      'main' => { 'temp' => 72.5 },
      'weather' => [{ 'description' => 'clear sky', 'icon' => '01d' }]
    }
  end
  
  describe '#initialize' do
    it 'initializes with api_key' do
      client = OpenWeatherMapClient.new(api_key: api_key)
      expect(client).to be_a(OpenWeatherMapClient)
    end
    
    it 'accepts custom base_url' do
      custom_url = 'https://custom.api.com'
      client = OpenWeatherMapClient.new(api_key: api_key, base_url: custom_url)
      expect(client.instance_variable_get(:@base_url)).to eq(custom_url)
    end
  end
  
  describe '#forecast' do
    before do
      stub_request(:get, 'https://api.openweathermap.org/data/2.5/weather')
        .with(query: hash_including('appid' => api_key))
        .to_return(
          status: 200,
          body: sample_current_weather_response.to_json,
          headers: { 'Content-Type' => 'application/json' }
        )
      
      stub_request(:get, 'https://api.openweathermap.org/data/2.5/forecast')
        .with(query: hash_including('appid' => api_key))
        .to_return(
          status: 200,
          body: sample_forecast_response.to_json,
          headers: { 'Content-Type' => 'application/json' }
        )
    end
    
    it 'returns a Forecast model' do
      forecast = client.forecast(
        lat: 40.7128,
        lon: -74.0060,
        zip_code: '10001',
        address: 'New York, NY'
      )
      
      expect(forecast).to be_a(Forecast)
      expect(forecast.zip_code).to eq('10001')
      expect(forecast.address).to eq('New York, NY')
      expect(forecast.current_temperature).to eq(72.5)
    end
    
    it 'fetches current weather and forecast' do
      client.forecast(
        lat: 40.7128,
        lon: -74.0060,
        zip_code: '10001',
        address: 'New York, NY'
      )
      
      expect(WebMock).to have_requested(:get, 'https://api.openweathermap.org/data/2.5/weather')
        .with(query: hash_including('lat' => match(/40\.7128/), 'lon' => match(/-74\.006/)))
      expect(WebMock).to have_requested(:get, 'https://api.openweathermap.org/data/2.5/forecast')
        .with(query: hash_including('lat' => match(/40\.7128/), 'lon' => match(/-74\.006/)))
    end
    
    it 'sends correct parameters to API' do
      client.forecast(
        lat: 40.7128,
        lon: -74.0060,
        zip_code: '10001',
        address: 'New York, NY',
        units: 'imperial'
      )
      
      expect(WebMock).to have_requested(:get, 'https://api.openweathermap.org/data/2.5/forecast')
        .with(query: hash_including(
          'lat' => match(/40\.7128/),
          'lon' => match(/-74\.006/),
          'units' => 'imperial',
          'appid' => api_key
        ))
    end
    
    it 'raises error on 401 (invalid API key) for current weather' do
      stub_request(:get, 'https://api.openweathermap.org/data/2.5/weather')
        .with(query: hash_including('appid' => api_key))
        .to_return(status: 401, body: { 'message' => 'Invalid API key' }.to_json)
      
      expect {
        client.forecast(lat: 40.7128, lon: -74.0060, zip_code: '10001', address: 'New York, NY')
      }.to raise_error(/Invalid API key/)
    end
    
    it 'raises error on 404 for forecast' do
      stub_request(:get, 'https://api.openweathermap.org/data/2.5/weather')
        .with(query: hash_including('appid' => api_key))
        .to_return(
          status: 200,
          body: sample_current_weather_response.to_json,
          headers: { 'Content-Type' => 'application/json' }
        )
      
      stub_request(:get, 'https://api.openweathermap.org/data/2.5/forecast')
        .with(query: hash_including('appid' => api_key))
        .to_return(
          status: 404,
          body: { 'message' => 'Not found' }.to_json,
          headers: { 'Content-Type' => 'application/json' }
        )
      
      expect {
        client.forecast(lat: 40.7128, lon: -74.0060, zip_code: '10001', address: 'New York, NY')
      }.to raise_error(/Weather data not found/)
    end
    
    it 'raises error on 429 (rate limit)' do
      # Disable retries for this test
      client_no_retry = OpenWeatherMapClient.new(api_key: api_key, base_url: base_url, max_retries: 0)
      stub_request(:get, 'https://api.openweathermap.org/data/2.5/weather')
        .with(query: hash_including('appid' => api_key))
        .to_return(status: 429)
      
      expect {
        client_no_retry.forecast(lat: 40.7128, lon: -74.0060, zip_code: '10001', address: 'New York, NY')
      }.to raise_error(/API rate limit exceeded/)
    end
    
    it 'raises error on 500' do
      # Disable retries for this test
      client_no_retry = OpenWeatherMapClient.new(api_key: api_key, base_url: base_url, max_retries: 0)
      stub_request(:get, 'https://api.openweathermap.org/data/2.5/weather')
        .with(query: hash_including('appid' => api_key))
        .to_return(status: 500)
      
      expect {
        client_no_retry.forecast(lat: 40.7128, lon: -74.0060, zip_code: '10001', address: 'New York, NY')
      }.to raise_error(/OpenWeatherMap API server error/)
    end
    
    it 'handles timeout errors' do
      stub_request(:get, 'https://api.openweathermap.org/data/2.5/weather')
        .with(query: hash_including('appid' => api_key))
        .to_timeout
      
      expect {
        client.forecast(lat: 40.7128, lon: -74.0060, zip_code: '10001', address: 'New York, NY')
      }.to raise_error(/timeout/i)
    end
  end
end
