# typed: true
# Model to encapsulate geocoding results
class GeocodeResult
  extend T::Sig
  
  sig { returns(Numeric) }
  attr_reader :latitude
  
  sig { returns(Numeric) }
  attr_reader :longitude
  
  sig { returns(String) }
  attr_reader :zip_code
  
  sig { returns(String) }
  attr_reader :address
  
  sig { params(latitude: Numeric, longitude: Numeric, zip_code: String, address: String).void }
  def initialize(latitude:, longitude:, zip_code:, address:)
    @latitude = T.let(latitude, Numeric)
    @longitude = T.let(longitude, Numeric)
    @zip_code = T.let(zip_code, String)
    @address = T.let(address, String)
  end
end
