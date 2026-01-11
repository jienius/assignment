require 'rails_helper'

RSpec.describe WeatherForecastParser do
  describe '.parse' do
    let(:sample_forecast_data) do
      {
        'list' => [
          {
            'dt' => Time.parse('2024-01-10 12:00:00').to_i,
            'main' => { 'temp' => 42.5 },
            'weather' => [{ 'description' => 'light rain', 'icon' => '10n' }]
          },
          {
            'dt' => Time.parse('2024-01-10 15:00:00').to_i,
            'main' => { 'temp' => 44.0 },
            'weather' => [{ 'description' => 'light rain', 'icon' => '10n' }]
          },
          {
            'dt' => Time.parse('2024-01-11 12:00:00').to_i,
            'main' => { 'temp' => 44.6 },
            'weather' => [{ 'description' => 'overcast clouds', 'icon' => '04n' }]
          },
          {
            'dt' => Time.parse('2024-01-11 15:00:00').to_i,
            'main' => { 'temp' => 33.2 },
            'weather' => [{ 'description' => 'overcast clouds', 'icon' => '04n' }]
          }
        ]
      }
    end
    
    let(:sample_current_weather_data) do
      {
        'main' => { 'temp' => 72.5 },
        'weather' => [{ 'description' => 'clear sky', 'icon' => '01d' }]
      }
    end
    
    it 'parses forecast data into Forecast model' do
      forecast = WeatherForecastParser.parse(
        forecast_data: sample_forecast_data,
        zip_code: '10001',
        address: 'New York, NY',
        current_weather_data: sample_current_weather_data
      )
      
      expect(forecast).to be_a(Forecast)
      expect(forecast.zip_code).to eq('10001')
      expect(forecast.address).to eq('New York, NY')
      expect(forecast.cached).to eq(false)
      expect(forecast.extended).to be_an(Array)
      expect(forecast.current_temperature).to eq(72.5)
    end
    
    it 'extracts current temperature from current weather data' do
      forecast = WeatherForecastParser.parse(
        forecast_data: sample_forecast_data,
        zip_code: '10001',
        address: 'New York, NY',
        current_weather_data: { 'main' => { 'temp' => 68.3 } }
      )
      
      expect(forecast.current_temperature).to eq(68.3)
    end
    
    it 'handles nil current weather data' do
      forecast = WeatherForecastParser.parse(
        forecast_data: sample_forecast_data,
        zip_code: '10001',
        address: 'New York, NY',
        current_weather_data: nil
      )
      
      expect(forecast.current_temperature).to be_nil
    end
    
    it 'handles missing temperature in current weather data' do
      forecast = WeatherForecastParser.parse(
        forecast_data: sample_forecast_data,
        zip_code: '10001',
        address: 'New York, NY',
        current_weather_data: { 'main' => {} }
      )
      
      expect(forecast.current_temperature).to be_nil
    end
    
    it 'groups forecast items by date' do
      forecast = WeatherForecastParser.parse(
        forecast_data: sample_forecast_data,
        zip_code: '10001',
        address: 'New York, NY',
        current_weather_data: sample_current_weather_data
      )
      
      # Should have 2 days worth of data
      expect(forecast.extended.length).to eq(2)
    end
    
    it 'calculates high and low temperatures for each day' do
      forecast = WeatherForecastParser.parse(
        forecast_data: sample_forecast_data,
        zip_code: '10001',
        address: 'New York, NY',
        current_weather_data: sample_current_weather_data
      )
      
      first_day = forecast.extended.first
      # First day has temps 42.5 and 44.0, so high should be 44.0 and low should be 42.5
      expect(first_day.high).to eq(44.0)
      expect(first_day.low).to eq(42.5)
      
      # Check that we have 2 days
      expect(forecast.extended.length).to eq(2)
    end
    
    it 'handles nil forecast data' do
      forecast = WeatherForecastParser.parse(
        forecast_data: nil,
        zip_code: '10001',
        address: 'New York, NY',
        current_weather_data: sample_current_weather_data
      )
      
      expect(forecast.extended).to eq([])
    end
    
    it 'handles empty forecast data' do
      forecast = WeatherForecastParser.parse(
        forecast_data: { 'list' => [] },
        zip_code: '10001',
        address: 'New York, NY',
        current_weather_data: sample_current_weather_data
      )
      
      expect(forecast.extended).to eq([])
    end
    
    it 'limits to 5 days of forecast' do
      # Create data for 6 days
      list = []
      6.times do |day|
        (0..7).each do |hour|
          list << {
            'dt' => Time.parse("2024-01-10 00:00:00").to_i + (day * 86400) + (hour * 3600),
            'main' => { 'temp' => 50.0 },
            'weather' => [{ 'description' => 'clear', 'icon' => '01d' }]
          }
        end
      end
      
      forecast_data = { 'list' => list }
      forecast = WeatherForecastParser.parse(
        forecast_data: forecast_data,
        zip_code: '10001',
        address: 'New York, NY',
        current_weather_data: sample_current_weather_data
      )
      
      expect(forecast.extended.length).to eq(5)
    end
  end
end
