module Content
  class FeedsController < ApplicationController
    def show
      @posts = Post.live.recent.includes(:category).limit(20)
    end
  end
end
