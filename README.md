# Weather Forecast Application

A Ruby on Rails application that accepts an address as input and retrieves forecast data for the given address.

## Features

- Accept an address as input
- Retrieve current temperature, high/low, and extended forecast
- Cache forecast data for 30 minutes by zip code
- Display cache indicator when results are pulled from cache

## Requirements

- Ruby 3.0.0
- Rails 6.1
- Redis (for caching)
- OpenWeatherMap API key

## Setup

1. Install dependencies:
   ```bash
   bundle install
   ```

2. Set up the database:
   ```bash
   rails db:create
   rails db:migrate
   ```

3. Configure Redis:
   Make sure Redis is installed and running on your system.

4. Set up environment variables:
   Create a `.env` file in the root directory:
   ```
   OPENWEATHERMAP_API_KEY=your_api_key_here
   REDIS_URL=redis://localhost:6379/0
   ```

   To get an OpenWeatherMap API key:
   1. Sign up at https://openweathermap.org/api
   2. Get your free API key from the dashboard
   3. Add it to your `.env` file

5. Start the Rails server:
   ```bash
   rails server
   ```

6. Visit http://localhost:3000

## Running Tests

```bash
bundle exec rspec
```

## How It Works

1. User enters an address
2. Application geocodes the address to get coordinates
3. Retrieves weather forecast from OpenWeatherMap API
4. Caches the result by zip code for 30 minutes
5. Displays the forecast with a cache indicator if applicable
