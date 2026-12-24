module Dragnet
  module Ext
    class Address::DoBeforeSavingAnswer < Answer::DoBeforeSaving
      def address
        Rails.logger.info "Answer is saved #{answer.id}"
        return if (text = answer.text_value).blank?

        Rails.logger.info "Enqueuing geocoding of #{text.inspect}"
        GeocodeAddressAnswer.enqueue(text:, answer_id: answer.id)
      end
    end
  end
end
