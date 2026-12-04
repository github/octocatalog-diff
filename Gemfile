source ENV.fetch('GEM_SOURCE', nil) || 'https://rubygems.org'

gemspec

group :development, :test do
  gem 'parallel_tests',      '~> 4.7'
  gem 'rake',                '~> 13.0'
  gem 'rspec',               '~> 3.13'
  gem 'rspec-retry',         '~> 0.6'
  gem 'rubocop',             '~> 1.66', require: false
  gem 'simplecov',           '~> 0.22'
  gem 'simplecov-erb',       '~> 1.0'
end
