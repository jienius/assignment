# typed: true
# Parser for transforming OpenWeatherMap API responses into Forecast model
class WeatherForecastParser
  extend T::Sig
  
  # Parse API responses into Forecast model
  sig do
    params(
      forecast_data: T.nilable(T::Hash[String, T.untyped]),
      zip_code: String,
      address: String,
      current_weather_data: T.nilable(T::Hash[String, T.untyped])
    ).returns(Forecast)
  end
  def self.parse(forecast_data:, zip_code:, address:, current_weather_data: nil)
    current_temp = extract_current_temperature(current_weather_data)
    
    Forecast.new(
      extended: format_extended_forecast(forecast_data),
      zip_code: zip_code,
      address: address,
      cached: false,
      current_temperature: current_temp
    )
  end
  
  private
  
  sig { params(current_weather_data: T.nilable(T::Hash[String, T.untyped])).returns(T.nilable(Numeric)) }
  def self.extract_current_temperature(current_weather_data)
    return nil unless current_weather_data
    
    temp = current_weather_data.dig('main', 'temp')
    return nil unless temp
    
    # Round to 1 decimal place for consistency
    temp.to_f.round(1)
  end
  
  sig { params(forecast: T.nilable(T::Hash[String, T.untyped])).returns(T::Array[DailyForecast]) }
  def self.format_extended_forecast(forecast)
    return [] unless forecast && forecast['list']
    
    # OpenWeatherMap 5-day forecast API returns 3-hour interval forecasts
    # 5 days * 24 hours / 3 hours = 40 items
    # Group forecast items by date to get daily summaries
    daily_forecasts = forecast['list'].group_by do |item|
      Time.at(item['dt']).to_date
    end
    
    # Take first 5 days and create DailyForecast objects
    daily_forecasts.map do |date, items|
      temps = items.map { |item| item.dig('main', 'temp') }.compact
      high = temps.empty? ? nil : temps.max.round(1)
      low = temps.empty? ? nil : temps.min.round(1)
      
      DailyForecast.new(
        date: date.strftime('%A, %B %d'),
        high: high,
        low: low,
        description: items.first.dig('weather', 0, 'description'),
        icon: items.first.dig('weather', 0, 'icon')
      )
    end.first(5)
  end
end
