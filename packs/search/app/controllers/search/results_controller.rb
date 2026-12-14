module Search
  class ResultsController < ApplicationController
    def index
      @query = params[:q].to_s.strip.first(200)
      @results = @query.present? ? Entry.search(@query) : []
      Shared::Events.publish("search.performed", query: @query, results: @results.size) if @query.present?
    end
  end
end
