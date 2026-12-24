module Dragnet
  class GeocodeAddressAnswer < Que::Job
    def run(text:, answer_id:)
      Rails.logger.info "Geocoding #{text.inspect} for answer #{answer_id}"
      unless (result = ::Geocoder.search(text).first)
        Rails.logger.warn "No geocoding found for #{text}"
        return
      end

      Dragnet::Answer.transaction do
        answer = Dragnet::Answer.find(answer_id)
        answer.float_value      = result.latitude
        answer.long_text_value  = text
        answer.short_text_value = result.state_code
        answer.meta[:tag] = :lat

        answer.reply.answers.create_with(
          float_value:      result.longitude,
          short_text_value: result.country_code,
          meta:             { tag: :long },
        ).find_or_create_by!(
          question_id:      answer.question_id,
          survey_id:        answer.survey_id,
        )
      end
    end
  end
end
