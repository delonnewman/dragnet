require_relative 'boot'

require 'rails'
require 'active_model/railtie'
require 'active_record/railtie'
require 'action_controller/railtie'
require 'action_mailer/railtie'
require 'action_text/engine'
require 'action_view/railtie'
require 'action_cable/engine'

Bundler.require(*Rails.groups)

require_relative '../lib/dragnet'

module Dragnet
  class Application < Rails::Application
    config.load_defaults 7.0

    config.time_zone = 'Mountain Time (US & Canada)'
    config.active_record.schema_format = :sql
    config.active_job.queue_adapter = :que

    # Don't generate system test files.
    config.generators.system_tests = nil
    config.autoload_lib(ignore: %w[extensions jobs])
  end
end
