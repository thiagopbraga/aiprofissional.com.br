module Content
  class PostsController < ApplicationController
    PER_PAGE = 10

    def index
      @page = [ params[:page].to_i, 1 ].max
      posts = Post.live.recent.includes(:category, :tags).offset((@page - 1) * PER_PAGE).limit(PER_PAGE + 1).to_a
      @next_page = posts.size > PER_PAGE
      @posts = posts.first(PER_PAGE)
    end

    def show
      @post = Post.live.includes(:category, :tags).find_by!(slug: params[:id])
    end
  end
end
