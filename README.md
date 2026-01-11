# Weather Forecast Application

A Ruby on Rails application that accepts an address and retrieves forecast data.

## Setup

### Docker (Recommended)

```bash
cp .env.example .env
# Edit .env and add OPENWEATHERMAP_API_KEY
docker-compose up
```

Visit http://localhost:3000

### Local

```bash
bundle install
export OPENWEATHERMAP_API_KEY=your_key_here
# Start Redis: brew services start redis (macOS) or docker run -d -p 6379:6379 redis:alpine
rails server
```

## Features

- Current temperature, high/low, and 5-day forecast
- 30-minute caching by zip code (Redis)
- Cache indicator display

## Configuration

- `OPENWEATHERMAP_API_KEY` (required): Get from https://openweathermap.org/api
- `REDIS_URL` (optional): Defaults to `redis://localhost:6379/0`
- `OPENWEATHERMAP_CACHE_DURATION` (optional): Defaults to 1800 seconds (30 minutes)

## Running Tests

```bash
bundle exec rspec
# Or with Docker:
docker-compose exec web bundle exec rspec
```
