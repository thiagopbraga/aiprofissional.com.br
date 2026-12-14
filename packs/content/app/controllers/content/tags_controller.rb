module Content
  class TagsController < ApplicationController
    def show
      @tag = Tag.find_by!(slug: params[:id])
      @posts = @tag.posts.live.recent.includes(:category)
    end
  end
end
