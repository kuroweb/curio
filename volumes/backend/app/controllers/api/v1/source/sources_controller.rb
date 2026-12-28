module Api
  module V1
    module Source
      class SourcesController < Api::ApplicationController
        ATTRIBUTES = %w[
          id name fetch_method url link_selector search_query search_attribute min_points fetch_interval_minutes enabled
          read_article_pages trending next_fetch_at last_succeeded_at item_count new_item_count all_items_new
          failure_count last_error
        ].freeze

        def index
          render json: { sources: ::Source.order(:id).map { |source| source_json(source) } }
        end

        def show
          render json: source_json(::Source.find(params.expect(:id)))
        end

        def create
          render json: source_json(::Source::Writer.call(::Source.new, source_params)), status: :created
        end

        def update
          render json: source_json(::Source::Writer.call(::Source.find(params.expect(:id)), source_params))
        end

        def destroy
          ::Source::Remover.call(::Source.find(params.expect(:id)))
          head :no_content
        end

        def deletion_preview
          render json: ::Source::Aggregation::DeletionPreview.call(::Source.find(params.expect(:id)))
        end

        def fetch
          source = ::Source::Crawling::Enqueuer.call(::Source.find(params.expect(:id)))
          render json: source_json(source), status: :accepted
        end

        private

        def source_params
          params.permit(:name, :fetch_method, :url, :link_selector, :search_query, :search_attribute, :min_points,
                        :fetch_interval_minutes, :enabled, :read_article_pages, :trending)
        end

        def source_json(source)
          source.as_json(only: ATTRIBUTES).merge("fetching" => source.fetch_queued?)
        end
      end
    end
  end
end
