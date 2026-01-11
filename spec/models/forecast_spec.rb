require 'rails_helper'

RSpec.describe Forecast, type: :model do
  describe '#initialize' do
    let(:daily_forecast) { DailyForecast.new(date: 'Monday, January 1', high: 75.0, low: 60.0, description: 'sunny', icon: '01d') }
    
    it 'initializes with required parameters' do
      forecast = Forecast.new(
        zip_code: '10001',
        address: 'New York, NY'
      )
      
      expect(forecast.zip_code).to eq('10001')
      expect(forecast.address).to eq('New York, NY')
      expect(forecast.extended).to eq([])
      expect(forecast.cached).to eq(false)
    end
    
    it 'initializes with all parameters' do
      forecast = Forecast.new(
        zip_code: '10001',
        address: 'New York, NY',
        extended: [daily_forecast],
        cached: true,
        current_temperature: 72.5
      )
      
      expect(forecast.zip_code).to eq('10001')
      expect(forecast.address).to eq('New York, NY')
      expect(forecast.extended).to eq([daily_forecast])
      expect(forecast.cached).to eq(true)
      expect(forecast.current_temperature).to eq(72.5)
    end
    
    it 'initializes with current_temperature' do
      forecast = Forecast.new(
        zip_code: '10001',
        address: 'New York, NY',
        current_temperature: 68.0
      )
      
      expect(forecast.current_temperature).to eq(68.0)
    end
  end
  
  describe '#to_h' do
    it 'converts forecast to hash' do
      daily_forecast = DailyForecast.new(date: 'Monday, January 1', high: 75.0, low: 60.0, description: 'sunny', icon: '01d')
      forecast = Forecast.new(
        zip_code: '10001',
        address: 'New York, NY',
        extended: [daily_forecast],
        cached: true
      )
      
      hash = forecast.to_h
      
      expect(hash[:zip_code]).to eq('10001')
      expect(hash[:address]).to eq('New York, NY')
      expect(hash[:cached]).to eq(true)
      expect(hash[:extended]).to be_an(Array)
      expect(hash[:extended].first).to eq(daily_forecast.to_h)
      expect(hash[:current_temperature]).to be_nil
    end
    
    it 'includes current_temperature in hash' do
      forecast = Forecast.new(
        zip_code: '10001',
        address: 'New York, NY',
        current_temperature: 75.0
      )
      
      hash = forecast.to_h
      expect(hash[:current_temperature]).to eq(75.0)
    end
    
    it 'converts extended forecasts to hashes' do
      forecast1 = DailyForecast.new(date: 'Monday, January 1', high: 75.0, low: 60.0)
      forecast2 = DailyForecast.new(date: 'Tuesday, January 2', high: 80.0, low: 65.0)
      forecast = Forecast.new(
        zip_code: '10001',
        address: 'New York, NY',
        extended: [forecast1, forecast2]
      )
      
      hash = forecast.to_h
      
      expect(hash[:extended].length).to eq(2)
      expect(hash[:extended].first[:date]).to eq('Monday, January 1')
      expect(hash[:extended].last[:date]).to eq('Tuesday, January 2')
    end
  end
end
