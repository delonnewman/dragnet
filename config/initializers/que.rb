Rails.application.configure do
  config.active_job.queue_adapter = :que
  config.action_mailer.deliver_later_queue_name = :default
  # config.action_mailbox.queues.incineration = :default
  # config.action_mailbox.queues.routing = :default
  # config.active_storage.queues.analysis = :default
  # config.active_storage.queues.purge = :default
end

