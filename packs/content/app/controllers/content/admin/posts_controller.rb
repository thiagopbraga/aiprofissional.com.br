module Content
  module Admin
    class PostsController < BaseController
      before_action :set_post, only: %i[show edit update destroy]

      def index
        @posts = Post.includes(:category).order(Arel.sql("published_at IS NULL DESC"), published_at: :desc, updated_at: :desc)
      end

      def show
      end

      def new
        @post = Post.new
      end

      def create
        @post = Post.new(post_params)

        if @post.save
          redirect_to admin_post_path(@post), notice: "Post criado."
        else
          render :new, status: :unprocessable_entity
        end
      end

      def edit
      end

      def update
        if @post.update(post_params)
          redirect_to admin_post_path(@post), notice: "Post atualizado."
        else
          render :edit, status: :unprocessable_entity
        end
      end

      def destroy
        @post.destroy!
        redirect_to admin_posts_path, notice: "Post excluído.", status: :see_other
      end

      private
        def set_post
          @post = Post.find_by!(slug: params[:id])
        end

        def post_params
          params.expect(post: %i[title slug category_id status published_at excerpt body source_title source_author source_url tag_list])
        end
    end
  end
end
