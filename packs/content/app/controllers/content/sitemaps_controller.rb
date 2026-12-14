module Content
  class SitemapsController < ApplicationController
    def show
      @posts = Post.live.recent
      @categories = Category.ordered
    end
  end
end
