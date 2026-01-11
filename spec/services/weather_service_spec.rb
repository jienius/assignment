require 'rails_helper'

RSpec.describe WeatherService do
  let(:api_key) { 'test_api_key' }
  let(:base_url) { 'https://api.openweathermap.org/data/2.5' }
  let(:mock_client) { instance_double(OpenWeatherMapClient) }
  let(:mock_cache) { instance_double(WeatherCache) }
  
  let(:sample_forecast_data) do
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
  
  let(:forecast) do
    daily = DailyForecast.new(date: 'Monday, January 1', high: 75.0, low: 60.0)
    Forecast.new(
      zip_code: '10001',
      address: 'New York, NY 10001',
      extended: [daily],
      cached: false
    )
  end
  
  before do
    allow(Rails.application.config.openweathermap).to receive(:api_key).and_return(api_key)
    allow(Rails.application.config.openweathermap).to receive(:api_base_url).and_return(base_url)
    allow(Rails.application.config.openweathermap).to receive(:cache_duration).and_return(30.minutes)
    
    # Mock Geocoder
    geocoder_result = double(
      latitude: 40.7128,
      longitude: -74.0060,
      postal_code: '10001',
      address: 'New York, NY 10001, USA',
      formatted_address: nil,
      data: {}
    )
    allow(Geocoder).to receive(:search).and_return([geocoder_result])
  end
  
  describe '#initialize' do
    it 'creates a client with API key from config' do
      service = WeatherService.new
      expect(service).to be_a(WeatherService)
    end
    
    it 'allows dependency injection of client' do
      # Allow mocking the client instance variable for testing
      service = WeatherService.new
      service.instance_variable_set(:@client, mock_client)
      expect(service.instance_variable_get(:@client)).to eq(mock_client)
    end
    
    it 'raises error if API key is missing' do
      allow(Rails.application.config.openweathermap).to receive(:api_key).and_return(nil)
      
      expect {
        WeatherService.new
      }.to raise_error(/API key is required/)
    end
  end
  
  describe '#get_forecast' do
    let!(:service) do
      service = WeatherService.new
      service.instance_variable_set(:@client, mock_client)
      service
    end
    let(:address) { 'New York, NY 10001' }
    
    before do
      # Stub the private cache_service method
      allow(service).to receive(:cache_service).and_return(mock_cache)
    end
    
    context 'when forecast is cached' do
      let(:cached_forecast) do
        Forecast.new(
          zip_code: '10001',
          address: address,
          extended: [],
          cached: true
        )
      end
      
      it 'returns cached forecast' do
        allow(mock_cache).to receive(:read).with(zip_code: '10001').and_return(cached_forecast)
        
        result = service.get_forecast(address)
        
        expect(result).to eq(cached_forecast)
        expect(result.cached).to eq(true)
      end
    end
    
    context 'when forecast is not cached' do
      before do
        allow(mock_cache).to receive(:read).with(zip_code: '10001').and_return(nil)
        allow(mock_client).to receive(:forecast).and_return(forecast)
        allow(mock_cache).to receive(:write)
      end
      
      it 'fetches forecast from API' do
        result = service.get_forecast(address)
        
        expect(mock_client).to have_received(:forecast).with(
          lat: 40.7128,
          lon: -74.0060,
          zip_code: '10001',
          address: address
        )
        expect(result).to eq(forecast)
      end
      
      it 'caches the result' do
        service.get_forecast(address)
        
        expect(mock_cache).to have_received(:write).with(
          forecast: forecast,
          zip_code: '10001'
        )
      end
    end
    
    context 'when address cannot be geocoded' do
      before do
        allow(Geocoder).to receive(:search).and_return([])
      end
      
      it 'raises error' do
        expect {
          service.get_forecast('Invalid Address')
        }.to raise_error(/Invalid address/)
      end
    end
    
    context 'when address has no zip code' do
      before do
        geocoder_result = double(
          latitude: 40.7128,
          longitude: -74.0060,
          postal_code: nil,
          address: 'New York, NY, USA',
          formatted_address: nil,
          data: {}
        )
        allow(Geocoder).to receive(:search).and_return([geocoder_result])
      end
      
      it 'raises error for generic address' do
        expect {
          service.get_forecast('New York, NY')
        }.to raise_error(/Invalid address/)
      end
    end
    
    context 'when geocoding fails' do
      before do
        allow(Geocoder).to receive(:search).and_raise(Geocoder::Error.new('Geocoding failed'))
      end
      
      it 'raises error with message' do
        expect {
          service.get_forecast(address)
        }.to raise_error(/Invalid address/)
      end
    end
  end
end
