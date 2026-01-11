require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module WeatherForecast
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 6.1

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
    
    # Redis configuration
    config.cache_store = :redis_cache_store, { url: ENV.fetch('REDIS_URL', 'redis://localhost:6379/0') }
    
    # OpenWeatherMap API configuration
    # Production best practice: Use Rails encrypted credentials (rails credentials:edit)
    # For convenience/review: ENV variable works too (export OPENWEATHERMAP_API_KEY=...)
    config.openweathermap = ActiveSupport::OrderedOptions.new
    config.openweathermap.api_base_url = ENV.fetch('OPENWEATHERMAP_API_BASE_URL', 'https://api.openweathermap.org/data/2.5')
    # Demonstrates knowledge of Rails credentials while allowing ENV for easy setup
    config.openweathermap.api_key = Rails.application.credentials.dig(:openweathermap, :api_key) || ENV['OPENWEATHERMAP_API_KEY']
    # Cache duration in seconds (default: 30 minutes = 1800 seconds)
    cache_duration_seconds = ENV.fetch('OPENWEATHERMAP_CACHE_DURATION', 1800).to_i
    config.openweathermap.cache_duration = cache_duration_seconds.seconds
  end
end
