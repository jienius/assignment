require 'rails_helper'

RSpec.describe GeocodeResult, type: :model do
  describe '#initialize' do
    it 'initializes with all required parameters' do
      result = GeocodeResult.new(
        latitude: 40.7128,
        longitude: -74.0060,
        zip_code: '10001',
        address: 'New York, NY'
      )
      
      expect(result.latitude).to eq(40.7128)
      expect(result.longitude).to eq(-74.0060)
      expect(result.zip_code).to eq('10001')
      expect(result.address).to eq('New York, NY')
    end
    
    it 'accepts numeric coordinates' do
      result = GeocodeResult.new(
        latitude: 40.7128,
        longitude: -74.0060,
        zip_code: '10001',
        address: 'New York, NY'
      )
      
      expect(result.latitude).to be_a(Numeric)
      expect(result.longitude).to be_a(Numeric)
    end
  end
end
