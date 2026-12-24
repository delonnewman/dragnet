Geocoder.configure(
  # street address geocoding service (default :nominatim)
  # lookup: :google,
  lookup: :nominatim,
  http_headers: {
    'User-Agent' => 'Dragnet v1.0'
  },

  logger: Rails.logger,

  # to use an API key:
  # api_key: Rails.application.credentials[:google_maps_api_key],

  # geocoding service request timeout, in seconds (default 3):
  timeout: 5,

  # set default units to kilometers:
  units: :km,
)
