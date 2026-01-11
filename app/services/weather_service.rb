# typed: true
# Service layer for weather forecasts
# Handles business logic including caching, orchestration, and error handling
class WeatherService
  extend T::Sig
  
  def self.cache_duration
    Rails.application.config.openweathermap.cache_duration
  end
  
  sig { void }
  def initialize
    api_key = Rails.application.config.openweathermap.api_key
    if api_key.blank?
      raise 'OpenWeatherMap API key is required. Set via OPENWEATHERMAP_API_KEY environment variable.'
    end
    
    base_url = Rails.application.config.openweathermap.api_base_url
    @client = T.let(OpenWeatherMapClient.new(api_key: api_key.to_s, base_url: base_url), OpenWeatherMapClient)
  end
  
  # Get forecast for an address
  # Returns Forecast model
  # Raises error if address cannot be found or geocoded
  sig { params(address: String).returns(Forecast) }
  def get_forecast(address)
    # Geocode address to get coordinates and zip code
    geocode_result = geocode_address(address)
    
    # Check cache first
    cached_forecast = read_from_cache(geocode_result)
    return cached_forecast if cached_forecast
    
    # Fetch forecast data from API (returns parsed Forecast)
    # Use the formatted address from geocoding, not the raw input
    begin
      forecast = @client.forecast(
        lat: geocode_result.latitude,
        lon: geocode_result.longitude,
        zip_code: geocode_result.zip_code,
        address: geocode_result.address
      )
    rescue => e
      # Handle API errors: log internally and return generic message to users
      raise handle_api_error(e)
    end
    
    # Cache the result
    write_to_cache(forecast, geocode_result)
    
    forecast
  end
  
  private
  
  sig { params(address: String).returns(GeocodeResult) }
  def geocode_address(address)
    # Use Geocoder gem to geocode address and extract zip code
    results = Geocoder.search(address)
    
    if results.nil? || results.empty?
      Rails.logger.error("Geocoding failed: Address not found: '#{address}'")
      raise "Invalid address. Please provide a valid address."
    end
    
    result = results.first
    
    # Extract coordinates
    lat = result.latitude
    lon = result.longitude
    
    if lat.nil? || lon.nil?
      Rails.logger.error("Geocoding failed: Missing coordinates for address '#{address}'")
      raise "Invalid address. Please provide a valid address."
    end
    
    # Extract zip code using Geocoder's postal_code method
    # Geocoder may return postal_code in different formats, try multiple methods
    zip_code = result.postal_code || 
               result.data&.dig('address', 'postcode') ||
               result.data&.dig('postcode')
    
    # Require zip code for caching - throw error if not found
    zip_code = zip_code.to_s.strip
    if zip_code.empty? || zip_code == 'unknown'
      Rails.logger.error("Geocoding failed: No zip code found for address '#{address}'")
      raise "Invalid address. Please provide a valid address."
    end
    
    # Get formatted/canonical address from geocoding result
    # Geocoder provides formatted_address for some providers, fallback to address method
    formatted_address = result.respond_to?(:formatted_address) ? result.formatted_address : result.address
    # Fallback to original address if formatted_address is empty
    formatted_address = formatted_address.to_s.strip
    formatted_address = address if formatted_address.empty?
    
    GeocodeResult.new(
      latitude: T.cast(lat, Numeric),
      longitude: T.cast(lon, Numeric),
      zip_code: zip_code,
      address: formatted_address
    )
  rescue Geocoder::OverQueryLimitError => e
    Rails.logger.error("Geocoding failed: Rate limit exceeded for address '#{address}': #{e.message}")
    raise "Invalid address. Please provide a valid address."
  rescue Geocoder::Error => e
    Rails.logger.error("Geocoding failed: #{e.class} for address '#{address}': #{e.message}")
    raise "Invalid address. Please provide a valid address."
  end
  
  sig { returns(WeatherCache) }
  def cache_service
    @cache_service ||= T.let(
      WeatherCache.new(cache_duration: self.class.cache_duration),
      WeatherCache
    )
  end
  
  sig { params(geocode_result: GeocodeResult).returns(T.nilable(Forecast)) }
  def read_from_cache(geocode_result)
    cache_service.read(zip_code: geocode_result.zip_code)
  end
  
  sig { params(forecast: Forecast, geocode_result: GeocodeResult).void }
  def write_to_cache(forecast, geocode_result)
    cache_service.write(
      forecast: forecast,
      zip_code: geocode_result.zip_code
    )
  end
  
  # Handle API errors: log internally and return generic message to users
  sig { params(error: StandardError).returns(StandardError) }
  def handle_api_error(error)
    Rails.logger.error("Weather API error: #{error.class}: #{error.message}")
    StandardError.new('An error occurred while retrieving weather information. Please try again.')
  end
end
