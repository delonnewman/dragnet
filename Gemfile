source "https://rubygems.org"
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby '3.4.9'

gem 'rails', '~> 7.2.3.1'

gem 'pg', '~> 1.1'
gem 'pghero'
gem 'pg_query', '>= 2'
gem 'que'
gem 'que-view'

gem 'activerecord-like'
gem 'activerecord-pull-alpha'
gem 'mini_sql'
gem 'pstore'

# HTTP
gem 'puma'
gem 'rack-cors'

# UI / Assets
gem 'bootstrap', '~> 5.2.3'
gem 'font-awesome-sass'
gem 'sprockets-rails'

gem 'chartkick'
gem 'mapkick-rb'

# Encoding / Data Format
gem 'murmurhash3'
gem 'rqrcode'
gem 'shortuuid'
gem 'addressable'

gem 'pagy'

# User data formats
gem 'csv'
gem 'caxlsx'
gem 'caxlsx_rails'
gem 'csv_builder'
gem 'jbuilder'

# Authentication
gem 'devise'
gem 'omniauth', '~> 2.1.1'
gem 'omniauth-rails_csrf_protection'
gem 'omniauth-apple'

# Analytics
gem 'ahoy_matey'

# Performance
gem 'oj'
gem 'fast_blank'
gem 'erubi'

# Language Extensions
gem 'invokable'
gem 'memo_wise'
gem 'rails-pattern_matching'

# Data
gem 'faker'
gem 'sentimental'
gem 'geocoder'


# TODO: Move to Dart Sass
gem 'sassc-rails'
gem 'phlex-rails'

gem 'el-toolkit', require: 'el/data_utils', github: 'delonnewman/el-toolkit'

gem 'mail'

group :test do
  gem 'simplecov', require: false
  gem 'simplecov-lcov', require: false

  gem 'rails-controller-testing'
end

group :development, :test do
  gem 'rspec'
  gem 'rspec-rails'

  gem 'gen-test', github: 'delonnewman/gen-test'

  gem 'brakeman'
  gem 'bullet'
  gem 'bundler-audit'
end

group :development do
  gem 'web-console'

  gem "rails_live_reload"
  gem 'rack-mini-profiler'

  gem 'dockerfile-rails'

  gem 'rubocop', require: false
  gem 'rubocop-rails', require: false
  gem 'rubocop-rake', require: false
  gem 'rubocop-performance', require: false
  gem 'rubocop-thread_safety', require: false
  gem 'rubocop-rspec', require: false
  gem 'rubocop-rspec_rails', require: false
  gem 'rubocop-i18n', require: false

  gem 'rbs', require: false
  gem 'steep', require: false

  gem 'rdoc', require: false
  gem 'rorvswild_theme_rdoc', require: false
end
