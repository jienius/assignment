# Redis configuration for caching
redis_url = ENV.fetch('REDIS_URL', 'redis://localhost:6379/0')

Redis.current = Redis.new(url: redis_url) rescue Redis.new
