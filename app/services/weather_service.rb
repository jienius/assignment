require 'httparty'

class WeatherService
  include HTTParty
  
  base_uri 'https://api.openweathermap.org/data/2.5'
  
  CACHE_DURATION = 30.minutes
  
  def initialize(api_key: nil)
    @api_key = api_key || ENV['OPENWEATHERMAP_API_KEY']
    raise 'OpenWeatherMap API key is required' if @api_key.blank?
  end
  
  # Get forecast for an address
  # Returns: { current: {...}, high_low: {...}, extended: [...], cached: boolean, zip_code: string }
  def get_forecast(address)
    zip_code = extract_zip_code(address)
    cache_key = "weather_forecast:#{zip_code}"
    
    # Check cache first
    cached_result = Rails.cache.read(cache_key)
    if cached_result
      cached_result[:cached] = true
      return cached_result
    end
    
    # Geocode address to get coordinates
    coordinates = geocode_address(address)
    return nil unless coordinates
    
    # Fetch current weather
    current_weather = fetch_current_weather(coordinates[:lat], coordinates[:lon])
    return nil unless current_weather
    
    # Fetch forecast (includes high/low and extended forecast)
    forecast = fetch_forecast(coordinates[:lat], coordinates[:lon])
    
    result = {
      current: format_current_weather(current_weather),
      high_low: extract_high_low(forecast),
      extended: format_extended_forecast(forecast),
      cached: false,
      zip_code: zip_code,
      address: address
    }
    
    # Cache the result for 30 minutes
    Rails.cache.write(cache_key, result, expires_in: CACHE_DURATION)
    
    result
  rescue => e
    Rails.logger.error("WeatherService error: #{e.message}")
    nil
  end
  
  private
  
  def geocode_address(address)
    # Use OpenWeatherMap's geocoding API
    response = self.class.get('/geo/1.0/direct', {
      query: {
        q: address,
        limit: 1,
        appid: @api_key
      }
    })
    
    if response.success? && response.parsed_response.any?
      location = response.parsed_response.first
      {
        lat: location['lat'],
        lon: location['lon'],
        zip_code: location['zip'] || extract_zip_from_address(address)
      }
    else
      nil
    end
  rescue => e
    Rails.logger.error("Geocoding error: #{e.message}")
    nil
  end
  
  def fetch_current_weather(lat, lon)
    response = self.class.get('/weather', {
      query: {
        lat: lat,
        lon: lon,
        appid: @api_key,
        units: 'imperial'
      }
    })
    
    response.success? ? response.parsed_response : nil
  rescue => e
    Rails.logger.error("Current weather fetch error: #{e.message}")
    nil
  end
  
  def fetch_forecast(lat, lon)
    response = self.class.get('/forecast', {
      query: {
        lat: lat,
        lon: lon,
        appid: @api_key,
        units: 'imperial'
      }
    })
    
    response.success? ? response.parsed_response : nil
  rescue => e
    Rails.logger.error("Forecast fetch error: #{e.message}")
    nil
  end
  
  def format_current_weather(data)
    {
      temperature: data.dig('main', 'temp'),
      feels_like: data.dig('main', 'feels_like'),
      description: data.dig('weather', 0, 'description'),
      humidity: data.dig('main', 'humidity'),
      wind_speed: data.dig('wind', 'speed'),
      pressure: data.dig('main', 'pressure'),
      visibility: data.dig('visibility')
    }
  end
  
  def extract_high_low(forecast)
    return nil unless forecast && forecast['list']
    
    temps = forecast['list'].first(8).map { |item| item.dig('main', 'temp') }.compact
    return nil if temps.empty?
    
    {
      high: temps.max.round(1),
      low: temps.min.round(1)
    }
  end
  
  def format_extended_forecast(forecast)
    return [] unless forecast && forecast['list']
    
    # Group by date and get daily forecasts
    daily_forecasts = forecast['list'].first(40).group_by do |item|
      Time.at(item['dt']).to_date
    end
    
    daily_forecasts.map do |date, items|
      temps = items.map { |item| item.dig('main', 'temp') }.compact
      {
        date: date.strftime('%A, %B %d'),
        high: temps.max.round(1),
        low: temps.min.round(1),
        description: items.first.dig('weather', 0, 'description'),
        icon: items.first.dig('weather', 0, 'icon')
      }
    end.first(5) # Return 5-day forecast
  end
  
  def extract_zip_code(address)
    # Try to extract zip code from address
    # US zip codes are 5 digits, sometimes followed by -4 digits
    zip_match = address.match(/\b(\d{5}(?:-\d{4})?)\b/)
    zip_match ? zip_match[1] : 'unknown'
  end
  
  def extract_zip_from_address(address)
    extract_zip_code(address)
  end
end
