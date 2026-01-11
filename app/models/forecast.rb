# typed: true
# Simple data object for weather forecast
class Forecast
  extend T::Sig
  
  sig { returns(T::Array[DailyForecast]) }
  attr_reader :extended
  
  sig { returns(String) }
  attr_reader :zip_code
  
  sig { returns(String) }
  attr_reader :address
  
  sig { returns(T::Boolean) }
  attr_reader :cached
  
  sig { returns(T.nilable(Numeric)) }
  attr_reader :current_temperature
  
  sig do
    params(
      zip_code: String,
      address: String,
      extended: T::Array[DailyForecast],
      cached: T::Boolean,
      current_temperature: T.nilable(Numeric)
    ).void
  end
  def initialize(zip_code:, address:, extended: [], cached: false, current_temperature: nil)
    @extended = T.let(extended, T::Array[DailyForecast])
    @zip_code = T.let(zip_code, String)
    @address = T.let(address, String)
    @cached = T.let(cached, T::Boolean)
    @current_temperature = T.let(current_temperature, T.nilable(Numeric))
  end
  
  # Convert to hash for caching and JSON serialization
  sig { returns(T::Hash[Symbol, T.untyped]) }
  def to_h
    {
      extended: @extended.map(&:to_h),
      zip_code: @zip_code,
      address: @address,
      cached: @cached,
      current_temperature: @current_temperature
    }
  end
end
