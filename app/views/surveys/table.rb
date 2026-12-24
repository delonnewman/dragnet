# frozen_string_literal: true

module Dragnet::Views::Surveys
  class Table < TabbedView
    def self.tab_name =  'Records'
    def self.tab_icon_class = 'fas fa-table'
    def self.path(survey, context) = context.survey_data_path(survey)

    def view_template
      div(class: 'container-fluid mt-3', hx: { ext: "morph" }) do
        div(id: 'data-grid-table') do
          if @grid.not_ready_for_replies?
            render NoQuestions.new(survey: @grid.survey)
          else
            render Tools.new(grid: @grid)
          end
        end
      end
    end
  end
end
