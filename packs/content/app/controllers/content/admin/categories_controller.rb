module Content
  module Admin
    class CategoriesController < BaseController
      before_action :set_category, only: %i[edit update destroy]

      def index
        @categories = Category.ordered
      end

      def new
        @category = Category.new
      end

      def create
        @category = Category.new(category_params)

        if @category.save
          redirect_to admin_categories_path, notice: "Categoria criada."
        else
          render :new, status: :unprocessable_entity
        end
      end

      def edit
      end

      def update
        if @category.update(category_params)
          redirect_to admin_categories_path, notice: "Categoria atualizada."
        else
          render :edit, status: :unprocessable_entity
        end
      end

      def destroy
        if @category.destroy
          redirect_to admin_categories_path, notice: "Categoria excluída.", status: :see_other
        else
          redirect_to admin_categories_path, alert: "A categoria tem posts e não pode ser excluída.", status: :see_other
        end
      end

      private
        def set_category
          @category = Category.find_by!(slug: params[:id])
        end

        def category_params
          params.expect(category: %i[name slug description position])
        end
    end
  end
end
