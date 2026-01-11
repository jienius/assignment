require 'rails_helper'

RSpec.describe DailyForecast, type: :model do
  describe '#initialize' do
    it 'initializes with all parameters' do
      forecast = DailyForecast.new(
        date: 'Monday, January 1',
        high: 75.0,
        low: 60.0,
        description: 'sunny',
        icon: '01d'
      )
      
      expect(forecast.date).to eq('Monday, January 1')
      expect(forecast.high).to eq(75.0)
      expect(forecast.low).to eq(60.0)
      expect(forecast.description).to eq('sunny')
      expect(forecast.icon).to eq('01d')
    end
    
    it 'allows nil values for optional parameters' do
      forecast = DailyForecast.new(date: 'Monday, January 1')
      
      expect(forecast.date).to eq('Monday, January 1')
      expect(forecast.high).to be_nil
      expect(forecast.low).to be_nil
      expect(forecast.description).to be_nil
      expect(forecast.icon).to be_nil
    end
  end
  
  describe '#to_h' do
    it 'converts forecast to hash' do
      forecast = DailyForecast.new(
        date: 'Monday, January 1',
        high: 75.0,
        low: 60.0,
        description: 'sunny',
        icon: '01d'
      )
      
      hash = forecast.to_h
      
      expect(hash[:date]).to eq('Monday, January 1')
      expect(hash[:high]).to eq(75.0)
      expect(hash[:low]).to eq(60.0)
      expect(hash[:description]).to eq('sunny')
      expect(hash[:icon]).to eq('01d')
    end
    
    it 'includes nil values in hash' do
      forecast = DailyForecast.new(date: 'Monday, January 1')
      
      hash = forecast.to_h
      
      expect(hash[:date]).to eq('Monday, January 1')
      expect(hash[:high]).to be_nil
      expect(hash[:low]).to be_nil
      expect(hash[:description]).to be_nil
      expect(hash[:icon]).to be_nil
    end
  end
end
