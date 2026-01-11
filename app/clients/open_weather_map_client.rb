# typed: true
require 'faraday'
require 'faraday/retry'

# HTTP client for OpenWeatherMap API
# Handles connection, retries, timeouts, and error handling
class OpenWeatherMapClient
  extend T::Sig
  
  BASE_URL = 'https://api.openweathermap.org/data/2.5'
  DEFAULT_TIMEOUT = 10
  DEFAULT_RETRIES = 3
  
  sig { params(api_key: String, base_url: String, timeout: Integer, max_retries: Integer).void }
  def initialize(api_key:, base_url: BASE_URL, timeout: DEFAULT_TIMEOUT, max_retries: DEFAULT_RETRIES)
    @api_key = T.let(api_key, String)
    @base_url = T.let(base_url, String)
    @timeout = T.let(timeout, Integer)
    @max_retries = T.let(max_retries, Integer)
  end
  
  # Get current weather by coordinates
  sig { params(lat: Numeric, lon: Numeric, units: String).returns(T::Hash[String, T.untyped]) }
  def current_weather(lat:, lon:, units: 'imperial')
    url = "#{@base_url}/weather"
    response = connection.get(url) do |req|
      req.params['lat'] = lat.to_s
      req.params['lon'] = lon.to_s
      req.params['units'] = units
      req.params['appid'] = @api_key
    end
    
    parse_response(response)
  end
  
  # Get 5-day forecast by coordinates
  # Parses the response and returns Forecast model
  sig { params(lat: Numeric, lon: Numeric, zip_code: String, address: String, units: String).returns(Forecast) }
  def forecast(lat:, lon:, zip_code:, address:, units: 'imperial')
    # Fetch both current weather and forecast in parallel for better performance
    current_data = current_weather(lat: lat, lon: lon, units: units)
    
    # Build full URL (same as curl) to avoid base URL concatenation issues
    url = "#{@base_url}/forecast"
    forecast_response = connection.get(url) do |req|
      req.params['lat'] = lat.to_s
      req.params['lon'] = lon.to_s
      req.params['units'] = units
      req.params['appid'] = @api_key
    end
    
    # Debug: log response status and body for 404s
    if forecast_response.status == 404
      actual_url = forecast_response.env&.url&.to_s || 'unknown'
      Rails.logger.error("OpenWeatherMap API 404: Status=#{forecast_response.status}, Body=#{forecast_response.body.inspect}, ActualURL=#{actual_url}, BaseURL=#{@base_url}")
    end
    
    forecast_data = parse_response(forecast_response)
    WeatherForecastParser.parse(
      forecast_data: forecast_data,
      current_weather_data: current_data,
      zip_code: zip_code,
      address: address
    )
  rescue Faraday::RetriableResponse => e
    # When retries are exhausted, extract the response and parse it
    # This will raise the appropriate error based on status code
    parse_response(e.response)
  rescue Faraday::TimeoutError => e
    raise "Request timeout: #{e.message}"
  rescue Faraday::ConnectionFailed => e
    # WebMock timeout might raise ConnectionFailed with "execution expired"
    if e.message.include?('timeout') || e.message.include?('expired')
      raise "Request timeout: #{e.message}"
    else
      raise "Connection failed: #{e.message}"
    end
  end
  
  private
  
  sig { returns(Faraday::Connection) }
  def connection
    @connection ||= Faraday.new do |conn|
      # JSON response parsing
      conn.response :json, content_type: /\bjson$/
      
      # Retry logic - automatically retries on 429, 500, 502, 503, 504
      conn.request :retry, {
        max: @max_retries,
        interval: 0.05,
        interval_randomness: 0.5,
        backoff_factor: 2,
        retry_statuses: [429, 500, 502, 503, 504],
        methods: [:get, :post],
        exceptions: [Faraday::TimeoutError, Faraday::ConnectionFailed]
      }
      
      # Timeout
      conn.options.timeout = @timeout
      conn.options.open_timeout = @timeout
      
      conn.adapter Faraday.default_adapter
    end
  end
  
  sig { params(response: Faraday::Response).returns(T::Hash[String, T.untyped]) }
  def parse_response(response)
    case response.status
    when 200
      body = response.body
      raise 'Empty response body' unless body
      # Faraday JSON middleware parses JSON responses, but Sorbet needs explicit cast
      T.cast(body, T::Hash[String, T.untyped])
    when 401
      body_msg = response.body.is_a?(Hash) ? response.body['message'] : response.body.to_s
      raise "Invalid API key (401): #{body_msg}. Check your OpenWeatherMap API key. Make sure OPENWEATHERMAP_API_KEY is set and valid."
    when 404
      body_msg = response.body.is_a?(Hash) ? response.body['message'] : response.body.to_s
      raise "Weather data not found (404): #{body_msg}. Check API key activation or API endpoint. API key may need activation (wait 10-60 min after signup)."
    when 429
      raise 'API rate limit exceeded. Please try again later.'
    when 500..599
      raise "OpenWeatherMap API server error (#{response.status})"
    else
      error_msg = response.body.is_a?(Hash) ? response.body['message'] : response.reason_phrase
      raise "OpenWeatherMap API error: #{response.status} - #{error_msg}"
    end
  rescue Faraday::TimeoutError => e
    raise "Request timeout: #{e.message}"
  rescue Faraday::ConnectionFailed => e
    raise "Connection failed: #{e.message}"
  rescue Faraday::ParsingError => e
    raise "Failed to parse API response: #{e.message}"
  end
end
