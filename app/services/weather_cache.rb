# typed: true
# Service for handling weather forecast caching in Redis
class WeatherCache
  extend T::Sig
  
  CACHE_KEY_PREFIX = 'weather_forecast:'
  
  sig { params(cache_duration: ActiveSupport::Duration).void }
  def initialize(cache_duration:)
    @cache_duration = T.let(cache_duration, ActiveSupport::Duration)
  end
  
  # Read forecast from cache by zip code
  sig { params(zip_code: String).returns(T.nilable(Forecast)) }
  def read(zip_code:)
    cache_key = build_cache_key(zip_code)
    cached_hash = Rails.cache.read(cache_key)
    return nil unless cached_hash
    
    # Deserialize from cached hash
    extended_array = cached_hash[:extended] || []
    extended = extended_array.map do |day_hash|
      DailyForecast.new(
        date: day_hash[:date] || '',
        high: day_hash[:high],
        low: day_hash[:low],
        description: day_hash[:description],
        icon: day_hash[:icon]
      )
    end
    
    Forecast.new(
      extended: extended,
      zip_code: cached_hash[:zip_code] || '',
      address: cached_hash[:address] || '',
      cached: true,
      current_temperature: cached_hash[:current_temperature]
    )
  end
  
  # Write forecast to cache by zip code
  sig { params(forecast: Forecast, zip_code: String).void }
  def write(forecast:, zip_code:)
    cache_key = build_cache_key(zip_code)
    Rails.cache.write(cache_key, forecast.to_h, expires_in: @cache_duration)
  end
  
  # Check if forecast exists in cache
  sig { params(zip_code: String).returns(T::Boolean) }
  def exists?(zip_code:)
    cache_key = build_cache_key(zip_code)
    Rails.cache.exist?(cache_key)
  end
  
  # Delete forecast from cache
  sig { params(zip_code: String).void }
  def delete(zip_code:)
    cache_key = build_cache_key(zip_code)
    Rails.cache.delete(cache_key)
  end
  
  private
  
  sig { params(zip_code: String).returns(String) }
  def build_cache_key(zip_code)
    "#{CACHE_KEY_PREFIX}#{zip_code}"
  end
end
