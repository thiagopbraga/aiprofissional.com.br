module Content
  class CategoriesController < ApplicationController
    def show
      @category = Category.find_by!(slug: params[:id])
      @posts = @category.posts.live.recent.includes(:tags)
    end
  end
end
