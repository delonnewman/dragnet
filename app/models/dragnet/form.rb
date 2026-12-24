module Dragnet
  # Forms show all records not just submitted ones (see Survey::Reporting#records)
  class Form < Survey
    has_many :records,
             class_name: 'Dragnet::Reply',
             dependent: :restrict_with_error,
             inverse_of: :survey
  end
end
