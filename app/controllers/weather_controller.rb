# typed: true
class WeatherController < ApplicationController
  extend T::Sig
  
  def index
    # Show the search form
  end
  
  def search
    address = params[:address]&.strip
    
    if address.blank?
      flash[:alert] = 'Please enter an address.'
      redirect_to root_path
      return
    end
    
    begin
      service = WeatherService.new
      @forecast = service.get_forecast(address)
      # Render search.html.erb with @forecast
    rescue => e
      # Error messages are already user-friendly from WeatherService
      flash[:alert] = e.message
      redirect_to root_path
    end
  end
end
