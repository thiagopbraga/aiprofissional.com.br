module Content
  module Admin
    class ImportsController < BaseController
      def new
        @import = Import.new
      end

      def create
        @import = Import.new(import_params)

        if @import.save
          render :new
        else
          render :new, status: :unprocessable_entity
        end
      end

      private
        def import_params
          params.expect(import: [ :category, :status, :update, :dry_run, files: [] ])
        end
    end
  end
end
