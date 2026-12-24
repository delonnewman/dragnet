Rails.application.configure do
  config.active_job.queue_adapter = :que
  config.action_mailer.deliver_later_queue_name = :default
  # config.action_mailbox.queues.incineration = :default
  # config.action_mailbox.queues.routing = :default
  # config.active_storage.queues.analysis = :default
  # config.active_storage.queues.purge = :default
end

Que::View.configure do |config|
  config.ui_username = Rails.application.credentials[:admin][:user]
  config.ui_password = Rails.application.credentials[:admin][:password]
  config.ui_secured_environments = ['production']
end
