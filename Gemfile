source 'https://rubygems.org'
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby '3.1.3'

gem 'rails', '~> 6.1.0'
gem 'puma', '~> 5.0'
gem 'sass-rails', '>= 6'
gem 'turbolinks', '~> 5'
gem 'jbuilder', '~> 2.7'
gem 'bootsnap', '>= 1.4.4', require: false

group :development, :test do
  gem 'byebug', platforms: [:mri, :mingw, :x64_mingw]
  gem 'rspec-rails', '~> 5.0'
  gem 'factory_bot_rails'
  gem 'rails-controller-testing'
end

group :development do
  gem 'web-console', '>= 4.1.0'
  gem 'listen', '~> 3.3'
  gem 'spring'
end

group :test do
  gem 'webmock'
  gem 'vcr'
end

gem 'sqlite3', '~> 1.4'
gem 'redis', '~> 4.5'
gem 'faraday', '~> 2.0'
gem 'faraday-retry', '~> 2.0'
gem 'geocoder', '~> 1.8'
gem 'sorbet-runtime'
gem 'dotenv-rails', groups: [:development, :test]
gem 'tzinfo-data', platforms: [:mingw, :mswin, :x64_mingw, :jruby]

group :development do
  gem 'sorbet-rails', '~> 0.7.0'
  gem 'tapioca', require: false
end
