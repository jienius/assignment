require 'rails_helper'

RSpec.describe WeatherController, type: :controller do
  let(:address) { 'New York, NY 10001' }
  let(:forecast) do
    daily = DailyForecast.new(date: 'Monday, January 1', high: 75.0, low: 60.0)
    Forecast.new(
      zip_code: '10001',
      address: address,
      extended: [daily],
      cached: false
    )
  end
  let(:weather_service) { instance_double(WeatherService) }
  
  before do
    allow(WeatherService).to receive(:new).and_return(weather_service)
  end
  
  describe 'GET #index' do
    it 'returns success' do
      get :index
      expect(response).to have_http_status(:success)
    end
  end
  
  describe 'GET #search' do
    context 'with valid address' do
      before do
        allow(weather_service).to receive(:get_forecast).with(address).and_return(forecast)
      end
      
      it 'returns success' do
        get :search, params: { address: address }
        expect(response).to have_http_status(:success)
      end
      
      it 'assigns @forecast' do
        get :search, params: { address: address }
        expect(assigns(:forecast)).to eq(forecast)
      end
      
      it 'calls WeatherService with address' do
        get :search, params: { address: address }
        expect(weather_service).to have_received(:get_forecast).with(address)
      end
    end
    
    context 'with blank address' do
      before do
        # Make it a spy by allowing the method
        allow(weather_service).to receive(:get_forecast)
      end
      
      it 'redirects to root with error message' do
        get :search, params: { address: '' }
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq('Please enter an address.')
      end
      
      it 'does not call WeatherService' do
        get :search, params: { address: '' }
        expect(weather_service).not_to have_received(:get_forecast)
      end
    end
    
    context 'when WeatherService raises an error' do
      before do
        allow(weather_service).to receive(:get_forecast).and_raise(StandardError.new('API Error'))
      end
      
      it 'redirects to root with error message' do
        get :search, params: { address: address }
        expect(response).to redirect_to(root_path)
        # Since we're mocking get_forecast, the error transformation in the service
        # doesn't run. The controller receives the raw error message.
        # Error transformation is tested in WeatherService specs.
        expect(flash[:alert]).to eq('API Error')
      end
    end
    
    context 'when address cannot be geocoded' do
      before do
        allow(weather_service).to receive(:get_forecast).and_raise(StandardError.new('Invalid address. Please provide a valid address.'))
      end
      
      it 'shows error message' do
        get :search, params: { address: 'Invalid Address' }
        expect(flash[:alert]).to eq('Invalid address. Please provide a valid address.')
      end
    end
  end
end
