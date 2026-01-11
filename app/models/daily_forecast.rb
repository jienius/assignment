# typed: true
# Model for a single day's forecast
class DailyForecast
  extend T::Sig
  
  sig { returns(String) }
  attr_reader :date
  
  sig { returns(T.nilable(Numeric)) }
  attr_reader :high
  
  sig { returns(T.nilable(Numeric)) }
  attr_reader :low
  
  sig { returns(T.nilable(String)) }
  attr_reader :description
  
  sig { returns(T.nilable(String)) }
  attr_reader :icon
  
  sig do
    params(
      date: String,
      high: T.nilable(Numeric),
      low: T.nilable(Numeric),
      description: T.nilable(String),
      icon: T.nilable(String)
    ).void
  end
  def initialize(date:, high: nil, low: nil, description: nil, icon: nil)
    @date = T.let(date, String)
    @high = T.let(high, T.nilable(Numeric))
    @low = T.let(low, T.nilable(Numeric))
    @description = T.let(description, T.nilable(String))
    @icon = T.let(icon, T.nilable(String))
  end
  
  # Convert to hash for serialization
  sig { returns(T::Hash[Symbol, T.untyped]) }
  def to_h
    {
      date: @date,
      high: @high,
      low: @low,
      description: @description,
      icon: @icon
    }
  end
end
