module Dragnet::Views::Surveys
  class Table::Tools < Dragnet::Views::Base
    include Phlex::Rails::Helpers::NumberWithDelimter

    def initialize(grid:)
      @grid = grid
    end

    def view_template
      div(
        id: 'data-grid-tools',
        class: 'd-flex justify-content-between align-items-center mb-2',
        hx: {
          trigger: 'rows-updated from:body',
          get: survey_data_tools_path(@grid.survey),
          swap: 'outerHTML'
        }
      ) do
        div(class: 'd-flex justify-content-start align-items-center') do
          div(class: 'me-2 text-muted') do
            number_with_delimiter @grid.record_count
            whitespace
            plain @grid.record_count == 1 ? 'record' : 'records'
          end
          if @grid.show_clear_filter?
            a(href: survey_data_path(@grid.survey), class: 'btn btn-sm btn-outline-secondary') do
              render Icon['far', 'times-circle']
              whitespace
              plain 'Clear Filters'
            end
          end
        end
      end
    end
  end
end
