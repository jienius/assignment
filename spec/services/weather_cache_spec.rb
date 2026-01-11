require 'rails_helper'

RSpec.describe WeatherCache do
  let(:cache_duration) { 30.minutes }
  let(:cache) { WeatherCache.new(cache_duration: cache_duration) }
  let(:zip_code) { '10001' }
  
  let(:forecast) do
    daily = DailyForecast.new(date: 'Monday, January 1', high: 75.0, low: 60.0, description: 'sunny', icon: '01d')
    Forecast.new(
      zip_code: zip_code,
      address: 'New York, NY',
      extended: [daily],
      cached: false
    )
  end
  
  describe '#initialize' do
    it 'initializes with cache_duration' do
      cache = WeatherCache.new(cache_duration: 1.hour)
      expect(cache).to be_a(WeatherCache)
    end
  end
  
  describe '#write' do
    it 'writes forecast to cache' do
      cache.write(forecast: forecast, zip_code: zip_code)
      
      cached_hash = Rails.cache.read("weather_forecast:#{zip_code}")
      expect(cached_hash).not_to be_nil
      expect(cached_hash[:zip_code]).to eq(zip_code)
      expect(cached_hash[:address]).to eq('New York, NY')
    end
    
    it 'uses correct cache key format' do
      cache.write(forecast: forecast, zip_code: zip_code)
      
      expect(Rails.cache).to exist("weather_forecast:#{zip_code}")
    end
  end
  
  describe '#read' do
    context 'when forecast exists in cache' do
      before do
        cache.write(forecast: forecast, zip_code: zip_code)
      end
      
      it 'returns Forecast object' do
        cached_forecast = cache.read(zip_code: zip_code)
        
        expect(cached_forecast).to be_a(Forecast)
        expect(cached_forecast.zip_code).to eq(zip_code)
        expect(cached_forecast.address).to eq('New York, NY')
        expect(cached_forecast.cached).to eq(true)
      end
      
      it 'deserializes extended forecast correctly' do
        cached_forecast = cache.read(zip_code: zip_code)
        
        expect(cached_forecast.extended).to be_an(Array)
        expect(cached_forecast.extended.first).to be_a(DailyForecast)
        expect(cached_forecast.extended.first.date).to eq('Monday, January 1')
      end
    end
    
    context 'when forecast does not exist in cache' do
      it 'returns nil' do
        result = cache.read(zip_code: '99999')
        expect(result).to be_nil
      end
    end
  end
  
  describe '#exists?' do
    it 'returns true when forecast exists in cache' do
      cache.write(forecast: forecast, zip_code: zip_code)
      
      expect(cache.exists?(zip_code: zip_code)).to eq(true)
    end
    
    it 'returns false when forecast does not exist in cache' do
      expect(cache.exists?(zip_code: '99999')).to eq(false)
    end
  end
  
  describe '#delete' do
    it 'deletes forecast from cache' do
      cache.write(forecast: forecast, zip_code: zip_code)
      expect(cache.exists?(zip_code: zip_code)).to eq(true)
      
      cache.delete(zip_code: zip_code)
      expect(cache.exists?(zip_code: zip_code)).to eq(false)
    end
  end
end
