# Configure Geocoder to use Nominatim (OpenStreetMap) - free, no API key required
# This provides geocoding and zip code extraction
Geocoder.configure(
  lookup: :nominatim,
  timeout: 5,
  units: :mi,
  http_headers: {
    "User-Agent" => "Weather Forecast App"
  }
)
